// El año elegido se conserva al pasar de un lugar a otro. El más reciente no figura en la dirección.
export function placePath(id, edition, latestEdition) {
	return withEdition('/lugar/' + id, edition, latestEdition);
}

export function placeListPath(levelSlug, id, edition, latestEdition) {
	return withEdition('/lugares/' + levelSlug + '/' + id, edition, latestEdition);
}

function withEdition(path, edition, latestEdition) {
	if (edition && edition !== latestEdition) {
		return path + '/' + edition;
	}
	return path;
}

export function mapUrlOfRegion(itemId) {
	return window.host + '/map/#/&!r' + itemId;
}

export function absoluteServerUrl(address) {
	if (/^https?:\/\//i.test(address)) {
		return address;
	}
	return window.host + address;
}
