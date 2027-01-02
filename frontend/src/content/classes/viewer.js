// Estado del visor vertical. Todo el recorrido ocupa una sola entrada del historial
// y la página que queda detrás es la de lo que se está viendo.
import Vue from 'vue';
import Api from './Api';
import site from './site';
import { recentlySeenKeys } from './seen';
import { alternate, pathOfItem } from './viewerQueue';

const QUERY_KEY = 'recorrido';
// Cuando quedan menos que estos por delante, se piden más.
const REFILL_BELOW = 3;
// La página de detrás se carga cuando terminó el desplazamiento, para no entrecortarlo.
const SETTLE_MILLISECONDS = 380;

export const viewer = Vue.observable({ isOpen: false, items: [], position: 0, isAway: false });

let originPath = null;
let requestedKey = null;
let followTimer = null;

export function openViewer(router, items, position) {
	originPath = router.currentRoute.path;
	requestedKey = null;
	viewer.items = items.slice();
	viewer.position = position;
	viewer.isAway = false;
	viewer.isOpen = true;
	keepingScroll(() => router.push(addressOf(currentItem())));
	refill();
}

export function currentItem() {
	return viewer.items[viewer.position];
}

export function moveViewer(router, step) {
	const next = viewer.position + step;
	if (next >= 0 && next < viewer.items.length) {
		viewer.position = next;
		window.clearTimeout(followTimer);
		followTimer = window.setTimeout(() => showPageBehind(router), SETTLE_MILLISECONDS);
		refill();
	}
}

function showPageBehind(router) {
	const address = addressOf(currentItem());
	// Dos reels de un mismo video largo comparten la página.
	if (router.currentRoute.path !== address.path) {
		keepingScroll(() => router.replace(address));
	}
}

/** Cierra y deja en la ficha de lo que se estaba viendo. */
export function closeViewer(router) {
	window.clearTimeout(followTimer);
	viewer.isOpen = false;
	viewer.isAway = false;
	const path = pathOfItem(currentItem());
	if (path === originPath) {
		router.back();
	} else {
		keepingScroll(() => router.replace({ path: path }));
	}
}

/** Muestra la página de lo que se está viendo y deja la posibilidad de volver al video. */
export function leaveToPage(router) {
	closeViewer(router);
	viewer.isAway = true;
}

/** Abre otra página, como la de quien firma la pieza, y deja la posibilidad de volver al video. */
export function leaveToPath(router, path) {
	window.clearTimeout(followTimer);
	viewer.isOpen = false;
	viewer.isAway = true;
	router.push(path);
}

export function resumeViewer(router) {
	const items = viewer.items;
	openViewer(router, items, viewer.position);
}

/** «Volver» del navegador cierra el visor. */
export function followRoute(route) {
	if (viewer.isOpen && !route.query[QUERY_KEY]) {
		window.clearTimeout(followTimer);
		viewer.isOpen = false;
	}
}

function addressOf(item) {
	return { path: pathOfItem(item), query: { [QUERY_KEY]: '1' } };
}

function keepingScroll(navigate) {
	site.keepScroll = true;
	navigate().finally(() => {
		site.keepScroll = false;
	});
}

function refill() {
	if (viewer.items.length - viewer.position > REFILL_BELOW) {
		return;
	}
	const last = viewer.items[viewer.items.length - 1];
	if (last.Key === requestedKey) {
		return;
	}
	requestedKey = last.Key;
	requestQueueAfter(last).then((queue) => {
		const walked = viewer.items.map((item) => item.Key);
		let more = alternate(queue.Videographies, queue.Videos, walked.concat(recentlySeenKeys()));
		// Cuando ya se vio todo, el recorrido sigue con lo visto en lugar de cortarse.
		if (more.length === 0) {
			more = alternate(queue.Videographies, queue.Videos, walked);
		}
		viewer.items = viewer.items.concat(more);
	});
}

function requestQueueAfter(item) {
	if (item.Kind === 'videography') {
		return Api.getViewerQueue('place', item.Data.PlaceId);
	} else {
		return Api.getViewerQueue('video', item.Data.Id);
	}
}
