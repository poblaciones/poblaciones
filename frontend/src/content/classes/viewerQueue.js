// Orden del recorrido vertical: sin dependencias, para poder probarlo.

export function videographyItem(videography) {
	return { Kind: 'videography', Key: 'videography/' + videography.PlaceId + '/' + videography.Topic, Data: videography };
}

export function videoItem(video) {
	return { Kind: 'video', Key: 'video/' + video.Id, Data: video };
}

/** La página que queda detrás del visor. La de un reel con video largo es la del largo. */
export function pathOfItem(item) {
	if (item.Kind === 'video') {
		return '/video/' + (item.Data.LongSlug || item.Data.Slug);
	}
	return '/lugar/' + item.Data.PlaceId + '/' + item.Data.Topic;
}

/** La dirección que se comparte abre la pieza, y no solo su página. */
export function sharePathOfItem(item) {
	if (item.Kind === 'video') {
		return '/video/' + item.Data.Slug;
	}
	return pathOfItem(item);
}

export function pathOfAuthor(author) {
	if (author.Type === 'author') {
		return '/autor/' + author.Slug;
	}
	return '/institucion/' + author.Slug;
}

/** Las piezas que se mantienen montadas: la actual y sus vecinas, con su distancia a la actual. */
export function mountedSlides(items, position) {
	const slides = [];
	items.forEach(function (item, index) {
		const offset = index - position;
		if (Math.abs(offset) <= 1) {
			slides.push({ item: item, offset: offset });
		}
	});
	return slides;
}

/** Alterna videografías y videos, sin repetir lo ya recorrido ni lo visto hace poco. */
export function alternate(videographies, videos, excludedKeys) {
	const excluded = new Set(excludedKeys);
	const groups = [videographies, videos].map((items) => {
		const kept = [];
		for (const item of items) {
			if (!excluded.has(item.Key)) {
				excluded.add(item.Key);
				kept.push(item);
			}
		}
		return kept;
	});
	const result = [];
	const longest = Math.max(groups[0].length, groups[1].length);
	for (let position = 0; position < longest; position++) {
		for (const group of groups) {
			if (position < group.length) {
				result.push(group[position]);
			}
		}
	}
	return result;
}
