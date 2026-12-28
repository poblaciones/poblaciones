export function formatDuration(totalSeconds) {
	const seconds = Math.round(Number(totalSeconds));
	const hours = Math.floor(seconds / 3600);
	const minutes = Math.floor((seconds % 3600) / 60);
	const rest = String(seconds % 60).padStart(2, '0');
	if (hours > 0) {
		return hours + ':' + String(minutes).padStart(2, '0') + ':' + rest;
	}
	return minutes + ':' + rest;
}

export function formatDate(isoDate) {
	if (!isoDate) {
		return '';
	}
	// Sin hora, «new Date» interpreta la fecha en UTC y puede mostrar el día anterior.
	const date = new Date(String(isoDate).substring(0, 10) + 'T12:00:00');
	return date.toLocaleDateString('es', { day: 'numeric', month: 'long', year: 'numeric' });
}

export function yearOf(isoDate) {
	return String(isoDate).substring(0, 4);
}

/** Párrafos de un texto plano, sin las líneas que solo tienen etiquetas (#...), propias de las redes. */
export function paragraphsOf(text) {
	if (!text) {
		return [];
	}
	const onlyHashtags = /^(\s*#\S+)+\s*$/;
	const paragraphs = [];
	text.split(/\r?\n\s*\r?\n/).forEach(function (block) {
		const lines = block.split(/\r?\n/).filter((line) => !onlyHashtags.test(line));
		const paragraph = lines.join('\n').trim();
		if (paragraph !== '') {
			paragraphs.push(paragraph);
		}
	});
	return paragraphs;
}

/** Posición del capítulo que corresponde al segundo indicado, o -1 si todavía no empezó ninguno. */
export function chapterIndexAt(chapters, second) {
	let found = -1;
	chapters.forEach(function (chapter, index) {
		if (Number(chapter.Second) <= second) {
			found = index;
		}
	});
	return found;
}

export function formatNumber(value, decimals) {
	if (value === null || value === undefined) {
		return '';
	}
	let maximum = decimals;
	if (maximum === undefined) {
		maximum = 0;
	}
	return Number(value).toLocaleString('es', { useGrouping: true, maximumFractionDigits: maximum });
}

export function formatPercent(value) {
	if (value === null || value === undefined) {
		return '';
	}
	return Number(value).toLocaleString('es', { minimumFractionDigits: 1, maximumFractionDigits: 1 }) + ' %';
}

export function formatShare(amount, base) {
	if (!base) {
		return '';
	}
	return formatPercent(amount / base * 100);
}
