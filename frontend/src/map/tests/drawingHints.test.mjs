import { describe, it, expect } from './_harness.mjs';
import DrawingHints from '@/map/classes/DrawingHints';

describe('DrawingHints: línea');

it('sin puntos solo invita a comenzar', () => {
	const text = DrawingHints.TextFor('LINE', { Points: 0 });
	expect(text.indexOf('comenzar la línea') > -1).toBe(true);
	expect(text.indexOf('Retroceso')).toBe(-1);
});

it('con dos puntos explica cómo terminar y cómo quitar el último', () => {
	const text = DrawingHints.TextFor('LINE', { Points: 2 });
	expect(text.indexOf('clic sobre el último punto o Enter') > -1).toBe(true);
	expect(text.indexOf('Retroceso: quitar el último punto') > -1).toBe(true);
	expect(text.indexOf('Esc: cancelar la línea') > -1).toBe(true);
});

it('con un solo punto todavía no ofrece terminar', () => {
	const text = DrawingHints.TextFor('LINE', { Points: 1 });
	expect(text.indexOf('Enter')).toBe(-1);
});

describe('DrawingHints: polígono');

it('antes del tercer vértice aclara que faltan vértices', () => {
	const text = DrawingHints.TextFor('POLYGON', { Points: 2 });
	expect(text.indexOf('al menos tres') > -1).toBe(true);
	expect(text.indexOf('Enter')).toBe(-1);
});

it('desde el tercer vértice explica cómo cerrar', () => {
	const text = DrawingHints.TextFor('POLYGON', { Points: 3 });
	expect(text.indexOf('clic sobre el primer vértice o Enter') > -1).toBe(true);
});

describe('DrawingHints: zona circular y puntos');

it('la zona circular pide primero el centro y después el radio', () => {
	expect(DrawingHints.TextFor('CIRCLE', { CenterSet: false }).indexOf('centro de la zona') > -1).toBe(true);
	expect(DrawingHints.TextFor('CIRCLE', { CenterSet: true }).indexOf('fijar el radio') > -1).toBe(true);
});

it('punto y comentario indican cómo dejar de anotar', () => {
	expect(DrawingHints.TextFor('MARKER', {}).indexOf('Esc: dejar de anotar') > -1).toBe(true);
	expect(DrawingHints.TextFor('COMMENT', {}).indexOf('ubicar el comentario') > -1).toBe(true);
});

it('una herramienta desconocida es un error', () => {
	let message = '';
	try {
		DrawingHints.TextFor('OTRA', {});
	} catch (error) {
		message = error.message;
	}
	expect(message).toBe('Herramienta de dibujo desconocida: OTRA');
});
