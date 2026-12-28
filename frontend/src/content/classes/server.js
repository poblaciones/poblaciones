// El sitio se sirve desde el principal y lee del transaccional, cuya dirección llega en la plantilla.
export function resolveServerUrl(metaContent, developmentHost, pageOrigin) {
	if (metaContent && !metaContent.startsWith('{{')) {
		return withoutTrailingSlash(metaContent);
	}
	if (developmentHost) {
		return withoutTrailingSlash(developmentHost);
	}
	return pageOrigin;
}

function withoutTrailingSlash(url) {
	return url.replace(/\/+$/, '');
}
