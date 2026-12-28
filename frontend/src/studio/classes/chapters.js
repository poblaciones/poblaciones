/** Capítulos de video: conversión de tiempos y texto para YouTube. */

// Condiciones de YouTube para mostrar capítulos en un video.
export const YOUTUBE_MINIMUM_CHAPTERS = 3;
export const YOUTUBE_MINIMUM_SECONDS = 10;
const OPENING_TITLE = 'Presentación';

export function formatTime(totalSeconds) {
	const hours = Math.floor(totalSeconds / 3600);
	const minutes = Math.floor((totalSeconds % 3600) / 60);
	const seconds = totalSeconds % 60;
	const twoDigits = function (value) {
		return String(value).padStart(2, '0');
	};
	if (hours > 0) {
		return hours + ':' + twoDigits(minutes) + ':' + twoDigits(seconds);
	}
	return twoDigits(minutes) + ':' + twoDigits(seconds);
}

/** Acepta «90», «1:30» o «1:02:30». Devuelve null si no es un tiempo. */
export function parseTime(text) {
	const trimmed = String(text).trim();
	if (!/^\d+(:[0-5]?\d){0,2}$/.test(trimmed)) {
		return null;
	}
	let total = 0;
	for (const part of trimmed.split(':')) {
		total = total * 60 + parseInt(part, 10);
	}
	return total;
}

export function sortChapters(chapters) {
	return chapters.slice().sort(function (first, second) {
		return first.Second - second.Second;
	});
}

/** Los capítulos tal como se publican en YouTube: el primero debe empezar en 00:00. */
export function youtubeChapters(chapters) {
	const sorted = sortChapters(chapters);
	if (sorted.length > 0 && sorted[0].Second > 0) {
		if (sorted[0].Second < YOUTUBE_MINIMUM_SECONDS) {
			sorted[0] = { Second: 0, Caption: sorted[0].Caption };
		} else {
			sorted.unshift({ Second: 0, Caption: OPENING_TITLE });
		}
	}
	return sorted;
}

/** Motivos por los que YouTube no mostraría los capítulos. */
export function youtubeChapterProblems(chapters, durationSeconds) {
	const published = youtubeChapters(chapters);
	const problems = [];
	if (published.length === 0) {
		return problems;
	}
	if (published.length < YOUTUBE_MINIMUM_CHAPTERS) {
		problems.push('YouTube requiere al menos ' + YOUTUBE_MINIMUM_CHAPTERS + ' capítulos.');
	}
	for (let index = 0; index < published.length; index++) {
		let end = durationSeconds;
		if (index + 1 < published.length) {
			end = published[index + 1].Second;
		}
		if (end && end - published[index].Second < YOUTUBE_MINIMUM_SECONDS) {
			problems.push('El capítulo «' + published[index].Caption + '» dura menos de ' + YOUTUBE_MINIMUM_SECONDS + ' segundos.');
		}
	}
	return problems;
}
