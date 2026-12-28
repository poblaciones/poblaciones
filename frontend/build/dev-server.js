require('./check-versions')();

// Suprimir DEP0060 (util._extend en http-proxy): es inocuo y no tiene fix
// disponible sin actualizar la dependencia
const _emit = process.emit.bind(process);
process.emit = function(event, ...args) {
	if (event === 'warning' && args[0] && args[0].code === 'DEP0060') return false;
	return _emit(event, ...args);
};

const config = require('../config');
if (!process.env.NODE_ENV) {
	process.env.NODE_ENV = JSON.parse(config.dev.env.NODE_ENV);
}

const path          = require('path');
const fs            = require('fs');
const https         = require('https');
const express       = require('express');
const webpack       = require('webpack');
const proxyMW       = require('http-proxy-middleware');
const history       = require('connect-history-api-fallback');
const devMiddleware = require('webpack-dev-middleware');
const hotMiddleware = require('webpack-hot-middleware');
const phpServer     = require('php-server');
const opn           = require('opn');
const webpackConfig = require('./webpack.dev.conf');

const appPORT         = parseInt(process.env.PORT) || config.dev.port;
const phpPORT         = appPORT + 2;
// dev-client.js elige al azar un puerto de este mismo rango.
const firstReloadPORT = appPORT + 10;
const RELOAD_PORTS    = 41;
const autoOpenBrowser = !!config.dev.autoOpenBrowser;

// Rutas que van al backend PHP
const phpPaths = [
	'/services', '/sitemap', '/handle', '/logs', '/ayuda', '/media', '/content/novedades/rss',
	'/oauthGoogle', '/oauthFacebook', '/authenticate',
	'/static/css', '/static/js', '/static/help',
	'/ark:/'
];

const requestMonitor = require('./request-monitor');

const app      = express();
const compiler = webpack(webpackConfig);

// ── Log de todo el tráfico entrante (incluye lo que no pasa por HPM) ────────
app.use(requestMonitor.logRequests);

// ── URL rewrites ────────────────────────────────────────────────────────────
app.use((req, res, next) => {
	const url = req.url;
	if      (url === '/users'  || url === '/users/')              req.url = '/backoffice.html';
	else if (url === '/admins' || url === '/admins/')             req.url = '/admins.html';
	else if (url === '/packs' || url === '/packs/')								req.url = '/packs.html';
	else if (url === '/table'  || url.startsWith('/table/'))      req.url = '/table.html';
	else if (url === '/cr'     || url === '/cr/')                 req.url = '/credentials.html';
	else if (url === '/map'    || url.startsWith('/map/'))        req.url = '/index.html';
	else if (url === '/studio' || url === '/studio/')             req.url = '/studio.html';
	else if (url === '/content' || url.startsWith('/content?') || (url.startsWith('/content/') && url !== '/content/novedades/rss')) req.url = '/content.html';
	next();
});

// ── Vendor: estático directo, no pasa más por PHP ────────────────────────────
// Relativo a frontend/build/dev-server.js -> frontend/static/vendor
app.use('/static/vendor', express.static('../static/vendor'));

// ── Pool de servidores PHP + cola FIFO ───────────────────────────────────────
// El server embebido de PHP procesa una request a la vez por proceso. En vez
// de dejar que varias conexiones entren en simultáneo al backlog TCP de una
// sola instancia (donde no se puede distinguir cuál ejecuta y cuáles esperan),
// se levantan N instancias y se asigna cada request a un slot libre. Si las N
// están ocupadas, la request queda en cola hasta que se libere alguna.
const PHP_POOL_SIZE = 1;
const phpBasePort   = phpPORT;
const phpPoolBusy   = new Array(PHP_POOL_SIZE).fill(false);

let phpReqCounter = 0;
const phpQueue    = [];         // items en espera de slot libre
const phpInFlight = new Map();  // id -> { url, method, queuedAt, startedAt, state, poolIdx }
const phpHistory  = [];         // últimas N, con tiempos de espera y ejecución
const PHP_HISTORY_MAX = 30;

function phpQueueGate(req, res, next) {
	const id = ++phpReqCounter;
	req._phpReqId = id;
	const queuedAt = Date.now();
	phpInFlight.set(id, {
		url: req.url, method: req.method,
		queuedAt, startedAt: null, state: 'queued', poolIdx: null
	});
	const item = { id, next };
	phpQueue.push(item);

	// El proxy no avisa cuando el navegador ya cortó el pedido y vence la espera: si el lugar no
	// se liberara acá, quedaría ocupado para siempre y toda la cola detenida.
	res.on('close', () => releaseIfAbandoned(id, item));

	tryDequeue();
}

function releaseIfAbandoned(id, item) {
	const entry = phpInFlight.get(id);
	if (entry) {
		if (entry.state === 'queued') {
			phpQueue.splice(phpQueue.indexOf(item), 1);
			entry.startedAt = Date.now();
		}
		recordPhpEnd(id, 'CLOSED_BY_CLIENT');
	}
}

function tryDequeue() {
	while (phpQueue.length > 0) {
		const freeIdx = phpPoolBusy.findIndex(busy => !busy);
		if (freeIdx === -1) return; // todos los slots ocupados
		const { id, next } = phpQueue.shift();
		phpPoolBusy[freeIdx] = true;
		const entry = phpInFlight.get(id);
		entry.startedAt = Date.now();
		entry.state      = 'running';
		entry.poolIdx    = freeIdx;
		next();
	}
}

function recordPhpEnd(id, status) {
	const entry = phpInFlight.get(id);
	if (entry) {
		phpInFlight.delete(id);
		const now = Date.now();
		phpHistory.unshift({
			url:        entry.url,
			method:     entry.method,
			status,
			waitMs:     entry.startedAt - entry.queuedAt,
			execMs:     now - entry.startedAt,
			poolIdx:    entry.poolIdx
		});
		if (phpHistory.length > PHP_HISTORY_MAX) phpHistory.pop();
		if (entry.poolIdx !== null) {
			phpPoolBusy[entry.poolIdx] = false;
		}
	}
	tryDequeue();
}

// ── Ruta fija de diagnóstico: la resuelve Express directamente, nunca PHP ───
app.get('/php_status', (req, res) => {
	const now = Date.now();
	res.json({
		active: Array.from(phpInFlight.values()).map(e => ({
			...e,
			waitedMs: (e.startedAt || now) - e.queuedAt,
			runningMs: e.startedAt ? now - e.startedAt : 0
		})),
		history:  phpHistory,
		poolBusy: phpPoolBusy,
		poolSize: PHP_POOL_SIZE
	});
});

// ── Proxy a PHP ─────────────────────────────────────────────────────────────
const phpProxyOptions = {
	// "target" es obligatorio para esta versión de http-proxy-middleware aunque
	// se use "router" para la resolución real por request; nunca se usa en la
	// práctica porque el gate siempre asigna poolIdx antes de llegar acá.
	target: 'http://127.0.0.1:' + phpBasePort,
	router(req) {
		return 'http://127.0.0.1:' + (phpBasePort + phpInFlight.get(req._phpReqId).poolIdx);
	},
	logLevel:     'warn',
	timeout:       600000,
	proxyTimeout:  600000,
	onProxyRes(proxyRes, req) {
		recordPhpEnd(req._phpReqId, proxyRes.statusCode);
	},
	onError(err, req, res) {
		console.error('[PHP proxy error]', req.url, err.message);
		recordPhpEnd(req._phpReqId, 'ERROR: ' + err.message);
		if (!res.headersSent) {
			res.writeHead(502, { 'Content-Type': 'text/plain' });
			res.end('PHP proxy error: ' + err.message);
		}
	}
};
phpPaths.forEach(context => {
	app.use(context, phpQueueGate);
	app.use(context, proxyMW(context, phpProxyOptions));
});

// ── Webpack ──────────────────────────────────────────────────────────────────
const dev = devMiddleware(compiler, {
	publicPath: webpackConfig.output.publicPath,
	quiet:      true
});
const hot = hotMiddleware(compiler, {
	log:       false,
	heartbeat: 2000
});
compiler.hooks.compilation.tap('html-webpack-plugin-after-emit', () => {
	hot.publish({ action: 'reload' });
});

app.use(history());
app.use(dev);

// ── Assets estáticos ─────────────────────────────────────────────────────────
const staticPath = path.posix.join(config.dev.assetsPublicPath, config.dev.assetsSubDirectory);
app.use(staticPath, express.static('./static'));

// ── PHP server (pool) ─────────────────────────────────────────────────────────
for (let i = 0; i < PHP_POOL_SIZE; i++) {
	const port = phpBasePort + i;
	phpServer({ port, base: '../services/web', router: '../services/web/resolve-dev.php' })
		.then(() => console.log('> PHP server #' + i + ' running at port ' + port))
		.catch(() => {});
}

// ── HTTPS server directo sobre Express (sin proxy intermedio) ────────────────
const credentials = {
	key:  fs.readFileSync('certs/valid-ssl-key.pem',  'utf8'),
	cert: fs.readFileSync('certs/valid-ssl-cert.pem', 'utf8')
};
const server = https.createServer(credentials, app);

// La recarga en caliente deja una conexión abierta por pestaña, y el navegador admite 6 por puerto.
// Van a puertos propios para no dejar sin lugar a los pedidos de la aplicación.
const reloadApp = express();
reloadApp.use(requestMonitor.logReloadConnections);
reloadApp.use(hot);
const reloadServers = [];
for (let i = 0; i < RELOAD_PORTS; i++) {
	reloadServers.push(https.createServer(credentials, reloadApp));
}

// Timeout de keep-alive por encima del del cliente (60 s)
// para evitar acumulación de sockets colgados
server.keepAliveTimeout = 65000;
server.headersTimeout   = 66000;

// ── Arranque ─────────────────────────────────────────────────────────────────
dev.waitUntilValid(() => {
	for (let i = 0; i < RELOAD_PORTS; i++) {
		reloadServers[i].listen(firstReloadPORT + i);
	}
	server.listen(appPORT, () => {
		const uri = 'https://127.0.0.1:' + appPORT;
		console.log('> ============================================');
		console.log('> Dev server:  ' + uri);
		console.log('> PHP backend: ports ' + phpBasePort + '-' + (phpBasePort + PHP_POOL_SIZE - 1));
		console.log('> Recarga en caliente: puertos ' + firstReloadPORT + '-' + (firstReloadPORT + RELOAD_PORTS - 1));
		console.log('> ============================================');
		if (autoOpenBrowser && process.env.NODE_ENV !== 'testing') {
			opn(uri);
		}
	});
});

module.exports = {
	close: () => {
		server.close();
		for (const reloadServer of reloadServers) {
			reloadServer.close();
		}
	}
};
