// El sitio público no usa CommonBootstrap: instala Vue Material y demás librerías de administración,
// que superan el peso admitido para la primera carga.
import Vue from 'vue';
import VueRouter from 'vue-router';
import App from './App';
import routes from './router/routes';
import Api from './classes/Api';
import { scrollPosition } from './router/scrollPosition';
import { resolveServerUrl } from './classes/server';
import { recordPageViews } from './classes/pageViews';
import './styles/site.css';

Vue.use(VueRouter);
Vue.config.productionTip = false;

const serverMeta = document.querySelector('meta[name="content-server"]').getAttribute('content');
window.host = resolveServerUrl(serverMeta, process.env.host, window.location.origin);
Api.isRestricted = document.querySelector('meta[name="content-restricted"]').getAttribute('content') === '1';

const basePath = document.querySelector('meta[name="content-base"]').getAttribute('content');
const router = new VueRouter({
	mode: 'history',
	base: basePath,
	routes: routes,
	scrollBehavior: scrollPosition
});

recordPageViews(router);

router.afterEach(function (to, from) {
	if (to.path !== from.path) {
		document.title = to.meta.title + ' - Poblaciones';
	}
});

new Vue({
	el: '#wrapper',
	router,
	render: (createElement) => createElement(App)
});
