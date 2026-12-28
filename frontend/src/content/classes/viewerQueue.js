// Orden del recorrido vertical: sin dependencias, para poder probarlo.

export function videographyItem(videography) {
	return { Kind: 'videography', Key: 'videography/' + videography.PlaceId + '/' + videography.Topic, Data: videography };
}

export function videoItem(video) {
	return { Kind: 'video', Key: 'video/' + video.Id, Data: video };
}

export function pathOfItem(item) {
	if (item.Kind === 'video') {
		return '/video/' + item.Data.Slug;
	}
	return '/lugar/' + item.Data.PlaceId + '/' + item.Data.Topic;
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
