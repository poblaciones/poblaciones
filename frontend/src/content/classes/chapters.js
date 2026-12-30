/** Tramos de la línea de tiempo, en segundos, uno por capítulo. Lo anterior al primero va sin título. */
export function chapterSegments(chapters, durationSeconds) {
	const starts = [];
	chapters.forEach(function (chapter) {
		const second = Number(chapter.Second);
		if (second < durationSeconds) {
			starts.push({ start: second, caption: chapter.Caption });
		}
	});
	if (starts.length === 0 || starts[0].start > 0) {
		starts.unshift({ start: 0, caption: '' });
	}
	return starts.map(function (segment, index) {
		let end = durationSeconds;
		if (index + 1 < starts.length) {
			end = starts[index + 1].start;
		}
		return { start: segment.start, end: end, caption: segment.caption };
	});
}

/** Proporción del tramo ya recorrida, entre 0 y 1. */
export function segmentProgress(segment, second) {
	const length = segment.end - segment.start;
	if (length <= 0) {
		return 0;
	}
	return Math.min(Math.max((second - segment.start) / length, 0), 1);
}

/** Posición izquierda de un rótulo centrado en «point» que no debe salirse de los límites. */
export function placeTooltip(point, width, limits) {
	return Math.max(Math.min(point - width / 2, limits.to - width), limits.from);
}
