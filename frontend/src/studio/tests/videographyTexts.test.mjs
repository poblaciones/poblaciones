import { describe, it, expect } from './_harness.mjs';
import { describeReport, filterTexts, groupOf, styleCaption } from '../classes/videographyTexts.js';

const texts = [
	{ Text: 'La salud en {nombre}', Status: 'A', Template: 'Salud' },
	{ Text: 'Otra frase', Status: 'P', Strategy: 'proporcion', Card: 'ninez' },
	{ Text: 'Cierre', Status: 'A' }
];

describe('Videografías: textos y rótulos');

it('agrupa cada frase según su origen', () => {
	expect(texts.map(groupOf)).toEqual(['Plantilla: Salud', 'proporcion / ninez', 'Generales']);
});

it('filtra por estado, origen y contenido', () => {
	expect(filterTexts(texts, { status: 'A', group: '', search: 'salud' })).toHaveLength(1);
	expect(filterTexts(texts, { status: '', group: 'Generales', search: '' })).toHaveLength(1);
	expect(filterTexts(texts, { status: 'R', group: '', search: '' })).toHaveLength(0);
});

it('escribe los estilos como se leen', () => {
	expect(styleCaption('celeste_verde')).toBe('Celeste y verde');
	expect(styleCaption('petroleo')).toBe('Petróleo');
});

it('informa el recálculo con el nombre de cada tema', () => {
	const report = { topics: { salud: { iguales: 2 }, otro: { iguales: 1 } } };
	expect(describeReport(report, { salud: 'Salud' }).map((row) => row.Topic)).toEqual(['otro', 'Salud']);
});
