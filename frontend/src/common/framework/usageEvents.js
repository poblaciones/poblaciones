// Sucesos de uso del sitio y del visor. Se agrupan para no hacer un pedido por cada uno.
const SEND_INTERVAL_MS = 30000;
const MAX_QUEUED = 50;

let queue = [];
let isScheduled = false;

export function recordUsage(event) {
	schedule();
	queue.push(event);
	if (queue.length >= MAX_QUEUED) {
		sendUsage();
	}
}

export function sendUsage() {
	if (queue.length === 0) {
		return;
	}
	const body = new URLSearchParams({ events: JSON.stringify(queue) });
	queue = [];
	navigator.sendBeacon(window.host + '/services/content/RegisterUse', body);
}

function schedule() {
	if (isScheduled) {
		return;
	}
	isScheduled = true;
	window.setInterval(sendUsage, SEND_INTERVAL_MS);
	window.addEventListener('pagehide', sendUsage);
}
