// La versión en la dirección evita que el navegador muestre un archivo anterior.
export function createMediaLocator(serverUrl, mediaUrl, mirrorUrls) {
	const mainBase = absoluteBase(serverUrl, mediaUrl);
	let preferredBase = mainBase;
	if (mirrorUrls.length > 0) {
		const index = Math.floor(Math.random() * mirrorUrls.length);
		preferredBase = absoluteBase(serverUrl, mirrorUrls[index]);
	}
	return {
		url(relativePath, version) {
			return buildAddress(preferredBase, relativePath, version);
		},
		// Para cuando la copia elegida no responde.
		fallbackUrl(relativePath, version) {
			return buildAddress(mainBase, relativePath, version);
		},
		// El cuerpo de una página guarda direcciones relativas a MediaUrl.
		rewriteBody(html) {
			return html.split('src="' + mediaUrl + '/').join('src="' + preferredBase + '/');
		}
	};
}

function absoluteBase(serverUrl, base) {
	const trimmed = base.replace(/\/+$/, '');
	if (/^https?:\/\//i.test(trimmed)) {
		return trimmed;
	}
	return serverUrl + trimmed;
}

function buildAddress(base, relativePath, version) {
	if (!relativePath) {
		return '';
	}
	let address = base + '/' + relativePath;
	if (version) {
		address += '?v=' + version;
	}
	return address;
}
