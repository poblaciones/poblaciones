// Puente que Arturito inyecta en cada página: Poblaciones no necesita compilarse de otra forma para probarse.
(() => {
	// Margen sin pedidos nuevos antes de dar la página por quieta: Vue pide datos en cadena.
	const QUIET_MILLISECONDS = 500;
	let pendingRequests = 0;
	let lastActivity = performance.now();

	const requestStarted = () => {
		pendingRequests += 1;
		lastActivity = performance.now();
	};
	const requestEnded = () => {
		pendingRequests -= 1;
		lastActivity = performance.now();
	};

	const originalSend = XMLHttpRequest.prototype.send;
	XMLHttpRequest.prototype.send = function (...parameters) {
		this.addEventListener('loadend', requestEnded, { once: true });
		originalSend.apply(this, parameters);
		requestStarted();
	};

	const originalFetch = window.fetch;
	window.fetch = (...parameters) => {
		requestStarted();
		return originalFetch.apply(window, parameters).finally(requestEnded);
	};

	const tilesLoaded = () => Array.from(document.querySelectorAll('img.leaflet-tile')).every((tile) => tile.complete);

	const leafletMap = () => {
		if (window.SegMap && window.SegMap.MapsApi && window.SegMap.MapsApi.map) {
			return window.SegMap.MapsApi.map;
		}
		return null;
	};

	window.__arturito = {
		isIdle: () => {
			const quiet = performance.now() - lastActivity >= QUIET_MILLISECONDS;
			return document.readyState === 'complete' && pendingRequests <= 0 && quiet && tilesLoaded();
		},
		// null si la pantalla no tiene un mapa de Leaflet.
		mapState: () => {
			const map = leafletMap();
			if (map === null) {
				return null;
			}
			const center = map.getCenter();
			return { zoom: map.getZoom(), latitude: center.lat, longitude: center.lng };
		},
	};
})();
