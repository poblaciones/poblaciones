import { describe, it, expect } from './_harness.mjs';
import { countChanges, describePending, describeReport, filterTexts, groupOf, styleCaption } from '../classes/videographyTexts.js';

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

it('cuenta las videografías que cambiarían', () => {
	const report = { topics: { salud: { iguales: 5, cifras: 2, contenido: 1, retiradas: 0 }, otro: { iguales: 1, retiradas: 3 } } };
	expect(countChanges(report)).toBe(6);
});

it('informa si conviene actualizar', () => {
	expect(describePending(0, 0)).toBe('No hay cambios para actualizar.');
	expect(describePending(1, 0)).toBe('Hay 1 cambio. Es recomendable hacer una actualización.');
	expect(describePending(7, 0)).toBe('Hay 7 cambios. Es recomendable hacer una actualización.');
	expect(describePending(0, 1)).toBe('Hay 1 lugar sin videografías. Es recomendable hacer una actualización.');
	expect(describePending(2, 3)).toBe('Hay 2 cambios y 3 lugares sin videografías. Es recomendable hacer una actualización.');
});
