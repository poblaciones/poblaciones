/** Extracción de cuadros de un video para elegir la carátula. */

const JPEG_QUALITY = 0.85;

function seek(video, second) {
	return new Promise(function (resolve) {
		video.onseeked = function () {
			resolve();
		};
		video.currentTime = second;
	});
}

function load(url) {
	return new Promise(function (resolve, reject) {
		const video = document.createElement('video');
		video.muted = true;
		video.preload = 'auto';
		video.crossOrigin = 'use-credentials';
		video.onloadeddata = function () {
			resolve(video);
		};
		video.onerror = function () {
			reject(new Error('No se pudo leer el video para tomar la carátula.'));
		};
		video.src = url;
	});
}

function capture(video) {
	const canvas = document.createElement('canvas');
	canvas.width = video.videoWidth;
	canvas.height = video.videoHeight;
	canvas.getContext('2d').drawImage(video, 0, 0);
	return canvas.toDataURL('image/jpeg', JPEG_QUALITY);
}

/** Devuelve un cuadro (data URL) por cada segundo pedido. */
export async function extractFrames(url, seconds) {
	const video = await load(url);
	const frames = [];
	for (const second of seconds) {
		await seek(video, Math.min(second, video.duration - 0.1));
		frames.push(capture(video));
	}
	return frames;
}

/** Momentos repartidos a lo largo del video; el primero es el que usa la conversión masiva. */
export function suggestedSeconds(durationSeconds, count) {
	const seconds = [Math.min(1, durationSeconds / 2)];
	for (let index = 1; index < count; index++) {
		seconds.push(durationSeconds * index / count);
	}
	return seconds;
}
