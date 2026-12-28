// Traduce la colección de una fila del inicio a los filtros de videos y a su dirección.
export function describeCollection(code, links, videoTypes) {
	const caption = captionOf(code, links, videoTypes);
	if (code === 'recent') {
		return { code: code, caption: caption, path: '/catalogo', isRecent: true };
	}
	if (code === 'maps') {
		return { code: code, caption: caption, path: '/explorar/maps', filters: { type: 'tutoriales', vertical: false } };
	}
	if (code === 'vertical') {
		return { code: code, caption: caption, path: '/explorar/vertical', filters: { vertical: true } };
	}
	if (code.startsWith('type:')) {
		return { code: code, caption: caption, path: '/explorar/' + code, filters: { type: code.substring(5) } };
	}
	if (code.startsWith('topic:')) {
		const slug = code.substring(6);
		return { code: code, caption: caption, path: '/tema/' + slug, filters: { topic: slug } };
	}
	// La fila de lugares muestra videografías, que todavía no existen.
	return null;
}

/** La colección donde se lista un video: define su ruta. */
export function collectionOfVideo(video, links, videoTypes) {
	let code = 'type:' + video.TypeSlug;
	if (Number(video.IsVertical) === 1) {
		code = 'vertical';
	} else if (video.TypeSlug === 'tutoriales') {
		code = 'maps';
	}
	return describeCollection(code, links, videoTypes);
}

function captionOf(code, links, videoTypes) {
	const link = links.find((item) => item.Block === 'home_row' && item.Url === code);
	if (link) {
		return link.Caption;
	}
	const type = (videoTypes || []).find((item) => 'type:' + item.Slug === code);
	if (type) {
		return type.CaptionPlural;
	}
	return 'Videos';
}
