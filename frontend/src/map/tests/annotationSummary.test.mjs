import { describe, it, expect } from './_harness.mjs';
import AnnotationSummary from '@/map/classes/AnnotationSummary';

describe('AnnotationSummary: resumen flotante en el mapa');

it('resume título, fecha y comentario, sin el tipo', () => {
	const summary = AnnotationSummary.For({ Type: 'MARKER', Description: 'Escuela sin rampa', DescriptionLong: 'Tiene escalones.', Date: '14/05/2026' });
	expect(summary).toEqual({ Title: 'Escuela sin rampa', Meta: '14/05/2026', Text: 'Tiene escalones.' });
});

it('sin título usa el nombre del tipo; sin comentario, el texto queda vacío', () => {
	const summary = AnnotationSummary.For({ Type: 'POLYGON', Description: '', DescriptionLong: null });
	expect(summary.Title).toBe('Zona');
	expect(summary.Meta).toBe('');
	expect(summary.Text).toBe('');
});

it('en lo recibido agrega el autor, o «Anónimo» si no lo hay', () => {
	expect(AnnotationSummary.For({ Type: 'COMMENT', Description: 'A', Status: 'new', AuthorName: 'Ana' }).Meta).toBe('De Ana');
	expect(AnnotationSummary.For({ Type: 'COMMENT', Description: 'A', Status: 'new', AuthorName: null }).Meta).toBe('De Anónimo');
});

it('en un elemento propio agrega quién lo creó, si se conoce', () => {
	expect(AnnotationSummary.For({ Type: 'MARKER', Description: 'A', Date: '14/05/2026', AuthorName: 'Ana Pérez' }).Meta).toBe('14/05/2026 · Por Ana Pérez');
	expect(AnnotationSummary.For({ Type: 'MARKER', Description: 'A', Date: '14/05/2026', AuthorName: null }).Meta).toBe('14/05/2026');
});

it('acorta el comentario largo con puntos suspensivos', () => {
	const text = AnnotationSummary.Shorten('a'.repeat(200));
	expect(text.length).toBe(AnnotationSummary.MAX_TEXT + 1);
	expect(text.substr(-1)).toBe('…');
	expect(AnnotationSummary.Shorten('  corto  ')).toBe('corto');
});
