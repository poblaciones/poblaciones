import { describe, it, expect } from './_harness.mjs';
import { analyzeSamples, problemsBeforeListening, summarize, toBase64 } from '../classes/voiceDiagnosis.js';

const RATE = 1000;

// Silencio, voz constante y silencio, con la duración en milisegundos de cada parte.
function samples(before, voice, after, level = 0.5) {
	const result = new Float32Array(before + voice + after);
	result.fill(level, before, before + voice);
	return result;
}

describe('Videografías: revisión de la voz');

it('no observa nada en una pieza que coincide con el índice', () => {
	const analysis = analyzeSamples(samples(100, 800, 100), RATE, { comienzo: 0.1, segundos: 1 });
	expect(analysis.problems).toEqual([]);
	expect(analysis.fileSeconds).toBe(1);
});

it('detecta que el índice corta antes de que termine la voz', () => {
	const analysis = analyzeSamples(samples(100, 800, 100), RATE, { comienzo: 0.1, segundos: 0.5 });
	expect(analysis.problems).toEqual(['La voz sigue después del punto de corte del índice']);
});

it('detecta un archivo más corto que lo indicado y terminado en plena voz', () => {
	const analysis = analyzeSamples(samples(100, 400, 0), RATE, { comienzo: 0.1, segundos: 1 });
	expect(analysis.problems).toEqual(['El archivo es más corto de lo que indica el índice', 'El archivo termina en plena voz']);
});

it('detecta una pieza muda', () => {
	const analysis = analyzeSamples(samples(100, 800, 100, 0.01), RATE, { comienzo: 0.1, segundos: 1 });
	expect(analysis.problems).toEqual(['Casi sin sonido']);
});

it('distingue lo que falta grabar de lo que el navegador tiene desactualizado', () => {
	expect(problemsBeforeListening({ Entry: null, Bytes: null }, 0)).toEqual(['Sin grabar: la oración queda muda']);
	expect(problemsBeforeListening({ Entry: {}, Bytes: null }, 0)).toEqual(['Figura en el índice pero falta el archivo']);
	expect(problemsBeforeListening({ Entry: {}, Bytes: 10 }, 8)).toEqual(['El navegador tiene guardada una versión distinta a la del servidor']);
	expect(problemsBeforeListening({ Entry: {}, Bytes: 10 }, 10)).toEqual([]);
});

it('resume oraciones mudas, piezas faltantes y con observaciones', () => {
	const good = { Entry: {}, Bytes: 10, problems: [] };
	const bad = { Entry: {}, Bytes: 10, problems: ['Saturada'] };
	const missing = { Entry: null, Bytes: null, problems: [] };
	expect(summarize([{ Pieces: [good, bad] }, { Pieces: [missing, good] }]))
		.toEqual({ lines: 2, muteLines: 1, missing: 1, withProblems: 1 });
});

it('codifica el audio para incluirlo en el archivo de diagnóstico', () => {
	expect(toBase64(new Uint8Array([72, 111, 108, 97]).buffer)).toBe('SG9sYQ==');
});
