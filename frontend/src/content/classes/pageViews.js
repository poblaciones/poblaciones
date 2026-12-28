import { recordUsage } from '@/common/framework/usageEvents';

const MAP_PATH = '/map';

/** Registra las páginas visitadas y los accesos al visor, con la página de origen. */
export function recordPageViews(router) {
	router.afterEach(function (to, from) {
		if (to.path !== from.path || from.name === null) {
			recordUsage({ t: 'page', page: to.name, path: to.path });
		}
	});
	document.addEventListener('click', function (event) {
		const link = event.target.closest('a[href]');
		if (link !== null && link.pathname.indexOf(MAP_PATH) === 0) {
			recordUsage({ t: 'map', from: router.currentRoute.name });
		}
	}, true);
}
