// Los textos importados llevan marcas en lugar de direcciones, que no se conocen al producir el video.
// Se guardan con la marca y se reemplazan al mostrarlos. En el sitio lo hace VideoLinkMarks.php.

const OWN_MARK = '{enlace_video}';
const LONG_MARK = '{enlace_video_largo}';

export function addressOfVideo(siteUrl, video) {
	return siteUrl + '/content/video/' + video.Slug;
}

/** El video largo solo cuenta si está publicado: antes su dirección no abre. */
export function publishedAddressOf(siteUrl, video) {
	if (video && video.Slug && video.Status === 'P') {
		return addressOfVideo(siteUrl, video);
	}
	return null;
}

/** Sin dirección del video largo se omite el renglón que lleva su marca. */
export function replaceLinkMarks(text, address, longAddress) {
	let result = text;
	if (longAddress !== null) {
		result = result.split(LONG_MARK).join(longAddress);
	} else if (result.includes(LONG_MARK)) {
		const lines = result.split('\n').filter((line) => !line.includes(LONG_MARK));
		result = lines.join('\n').replace(/\n{3,}/g, '\n\n').trim();
	}
	return result.split(OWN_MARK).join(address);
}
