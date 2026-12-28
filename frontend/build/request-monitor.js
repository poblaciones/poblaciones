// Registro de pedidos del servidor de desarrollo. Un pedido que el navegador muestra pendiente
// y no figura acá como [REQ] nunca salió del navegador.
const SLOW_MS = 10000;
const CHECK_MS = 10000;

const pendingRequests = new Map();
const openReloadConnections = new Map();
let requestCounter = 0;

function browserName(userAgent) {
	const agent = userAgent || '';
	if (agent.indexOf('Firefox/') >= 0) {
		return 'Firefox';
	}
	if (agent.indexOf('Edg/') >= 0) {
		return 'Edge';
	}
	if (agent.indexOf('Chrome/') >= 0) {
		return 'Chrome';
	}
	return 'otro';
}

function logRequests(req, res, next) {
	const id = ++requestCounter;
	const startedAt = Date.now();
	const description = '#' + id + ' ' + browserName(req.headers['user-agent'])
		+ '  ' + req.method + ' ' + req.originalUrl;
	console.log('[REQ] ' + new Date().toISOString() + '  ' + description);
	pendingRequests.set(id, { description: description, startedAt: startedAt });

	res.on('close', () => {
		pendingRequests.delete(id);
		const elapsed = Date.now() - startedAt;
		if (!res.writableFinished) {
			console.log('[CORTADO] ' + description + '  sin respuesta completa a los ' + elapsed + ' ms');
		} else if (elapsed >= SLOW_MS || res.statusCode >= 400) {
			console.log('[FIN] ' + description + '  ' + res.statusCode + ' en ' + elapsed + ' ms');
		}
	});
	next();
}

function describeReloadConnections() {
	const countByBrowser = {};
	for (const browser of openReloadConnections.values()) {
		countByBrowser[browser] = (countByBrowser[browser] || 0) + 1;
	}
	const parts = [];
	for (const browser of Object.keys(countByBrowser)) {
		parts.push(browser + ': ' + countByBrowser[browser]);
	}
	if (parts.length === 0) {
		return 'ninguna';
	}
	return parts.join(', ');
}

function logReloadConnections(req, res, next) {
	const id = ++requestCounter;
	openReloadConnections.set(id, browserName(req.headers['user-agent']));
	console.log('[HMR] conexiones abiertas -> ' + describeReloadConnections());
	res.on('close', () => {
		openReloadConnections.delete(id);
		console.log('[HMR] conexiones abiertas -> ' + describeReloadConnections());
	});
	next();
}

function reportSlowRequests() {
	const now = Date.now();
	for (const request of pendingRequests.values()) {
		const elapsed = now - request.startedAt;
		if (elapsed >= SLOW_MS) {
			console.log('[PENDIENTE] ' + request.description + '  hace ' + Math.round(elapsed / 1000) + ' s');
		}
	}
}

setInterval(reportSlowRequests, CHECK_MS).unref();

module.exports = { logRequests, logReloadConnections };
