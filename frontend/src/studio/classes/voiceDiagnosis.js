// Mide cada pieza de voz como la recorta el reproductor (videography/sintesis/locucion.js).

export const SAMPLE_RATE = 24000;

const START_LEVEL = 0.1;
const SILENT_PEAK = 0.05;
const CLIPPING_LEVEL = 0.99;
const CLIPPING_SHARE = 0.001;
const TOLERANCE_SECONDS = 0.05;
const EDGE_SECONDS = 0.005;
const ABRUPT_LEVEL = 0.3;

function peakOf(samples, from, to) {
	let peak = 0;
	for (let position = from; position < to; position++) {
		peak = Math.max(peak, Math.abs(samples[position]));
	}
	return peak;
}

function clippedShare(samples) {
	let clipped = 0;
	for (let position = 0; position < samples.length; position++) {
		if (Math.abs(samples[position]) >= CLIPPING_LEVEL) {
			clipped++;
		}
	}
	return clipped / samples.length;
}

function voiceStart(samples, peak) {
	for (let position = 0; position < samples.length; position++) {
		if (Math.abs(samples[position]) > peak * START_LEVEL) {
			return position;
		}
	}
	return 0;
}

export function analyzeSamples(samples, rate, entry) {
	const peak = peakOf(samples, 0, samples.length);
	const from = Math.max(voiceStart(samples, peak) - Math.round(entry.comienzo * rate), 0);
	const to = from + Math.round(entry.segundos * rate);
	const problems = [];
	if (peak < SILENT_PEAK) {
		problems.push('Casi sin sonido');
	} else {
		if (to > samples.length + TOLERANCE_SECONDS * rate) {
			problems.push('El archivo es más corto de lo que indica el índice');
		}
		if (to < samples.length && peakOf(samples, to, samples.length) > peak * START_LEVEL) {
			problems.push('La voz sigue después del punto de corte del índice');
		}
		const edge = Math.max(samples.length - Math.round(EDGE_SECONDS * rate), 0);
		if (peakOf(samples, edge, samples.length) > peak * ABRUPT_LEVEL) {
			problems.push('El archivo termina en plena voz');
		}
		if (clippedShare(samples) > CLIPPING_SHARE) {
			problems.push('Saturada');
		}
	}
	return { fileSeconds: samples.length / rate, peak: peak, problems: problems };
}

/** Lo que se sabe de la pieza sin abrir el audio, y lo que difiere entre el navegador y el servidor. */
export function problemsBeforeListening(piece, downloadedBytes) {
	if (piece.Entry === null) {
		return ['Sin grabar: la oración queda muda'];
	}
	if (piece.Bytes === null) {
		return ['Figura en el índice pero falta el archivo'];
	}
	if (downloadedBytes !== piece.Bytes) {
		return ['El navegador tiene guardada una versión distinta a la del servidor'];
	}
	return [];
}

export function summarize(lines) {
	const summary = { lines: lines.length, muteLines: 0, missing: 0, withProblems: 0 };
	for (const line of lines) {
		let isMute = false;
		for (const piece of line.Pieces) {
			if (piece.Entry === null || piece.Bytes === null) {
				summary.missing++;
				isMute = true;
			} else if (piece.problems.length > 0) {
				summary.withProblems++;
			}
		}
		if (isMute) {
			summary.muteLines++;
		}
	}
	return summary;
}

export function toBase64(buffer) {
	const bytes = new Uint8Array(buffer);
	let binary = '';
	for (let position = 0; position < bytes.length; position++) {
		binary += String.fromCharCode(bytes[position]);
	}
	return btoa(binary);
}
