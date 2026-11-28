export default ViewUrl;

// Vistas: la dirección del visor al momento de guardarse (ruta y fragmento, sin dominio), con todo lo que
// la ruta refleja. Restituirla recarga el visor desde esa dirección.
function ViewUrl() {
}

ViewUrl.DEFAULT_TITLE = 'Vista del mapa';

// Dentro de una cartografía, el título sugerido es «Vista en <título de la cartografía>».
ViewUrl.SuggestedTitle = function (workName) {
	if (workName) {
		return 'Vista en ' + workName;
	}
	return ViewUrl.DEFAULT_TITLE;
};

// Solo se siguen rutas del sitio: una lista compartida no debe poder llevar a otro dominio ni ejecutar código.
ViewUrl.IsSafe = function (url) {
	if (typeof url !== 'string' || url.charAt(0) !== '/') {
		return false;
	}
	var second = url.charAt(1);
	if (second === '/' || second === '\\') {
		return false;
	}
	return /[\x00-\x20\x7F]/.test(url) === false;
};

ViewUrl.Absolute = function (url, origin) {
	if (ViewUrl.IsSafe(url) === false) {
		throw new Error('La dirección de la vista no es válida.');
	}
	return origin + url;
};

// Argumento de la ruta guardado en el historial: lo que sigue a «#».
ViewUrl.RouteOf = function (url) {
	var hashAt = url.indexOf('#');
	if (hashAt === -1) {
		return '';
	}
	return url.substr(hashAt + 1);
};

// Restituye la vista en esta pestaña: se pierde lo que estaba activo en el visor, incluida la selección.
// La dirección se pone con pushState y no con un cambio de fragmento: este dispararía popstate y el visor,
// al reaccionar, volvería a escribir la ruta con lo poco que ya cargó antes de que la página se recargue.
ViewUrl.Restore = function (url, target, history) {
	ViewUrl.Absolute(url, target.origin);
	history.pushState({ route: ViewUrl.RouteOf(url) }, '', url);
	target.reload();
};

// Abre la vista en una pestaña nueva, sin tocar el visor actual.
ViewUrl.OpenInNewTab = function (url, target, opener) {
	opener.open(ViewUrl.Absolute(url, target.origin), '_blank', 'noopener');
};
