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

export const viewer = Vue.observable({ isOpen: false, items: [], position: 0, isAway: false });

let originPath = null;
let requestedKey = null;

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
		keepingScroll(() => router.replace(addressOf(currentItem())));
		refill();
	}
}

/** Cierra y deja en la ficha de lo que se estaba viendo. */
export function closeViewer(router) {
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

export function resumeViewer(router) {
	const items = viewer.items;
	openViewer(router, items, viewer.position);
}

/** «Volver» del navegador cierra el visor. */
export function followRoute(route) {
	if (viewer.isOpen && !route.query[QUERY_KEY]) {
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
		const more = alternate(queue.Videographies, queue.Videos, walked.concat(recentlySeenKeys()));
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
