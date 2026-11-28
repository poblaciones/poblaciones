import { describe, it, expect } from './_harness.mjs';
import PolylineDrawing from '@/map/classes/PolylineDrawing';

function pointAt(n) {
	return { lat: n, lng: n * 2 };
}

describe('PolylineDrawing: línea');

it('se puede terminar desde el segundo punto, sobre el último', () => {
	const drawing = new PolylineDrawing('LINE');
	drawing.AddPoint(pointAt(1));
	expect(drawing.CanFinish()).toBe(false);
	expect(drawing.FinishIndexes()).toEqual([]);
	drawing.AddPoint(pointAt(2));
	expect(drawing.CanFinish()).toBe(true);
	expect(drawing.FinishIndexes()).toEqual([1]);
});

describe('PolylineDrawing: polígono');

it('se cierra desde el tercer vértice, sobre el último o el primero', () => {
	const drawing = new PolylineDrawing('POLYGON');
	drawing.AddPoint(pointAt(1));
	drawing.AddPoint(pointAt(2));
	expect(drawing.CanFinish()).toBe(false);
	drawing.AddPoint(pointAt(3));
	expect(drawing.FinishIndexes()).toEqual([2, 0]);
});

describe('PolylineDrawing: quitar puntos');

it('quita el último punto y vuelve a exigir el mínimo', () => {
	const drawing = new PolylineDrawing('POLYGON');
	drawing.AddPoint(pointAt(1));
	drawing.AddPoint(pointAt(2));
	drawing.AddPoint(pointAt(3));
	drawing.RemoveLast();
	expect(drawing.Count()).toBe(2);
	expect(drawing.CanFinish()).toBe(false);
	expect(drawing.Points()).toEqual([pointAt(1), pointAt(2)]);
});

it('quitar sin puntos no falla', () => {
	const drawing = new PolylineDrawing('LINE');
	drawing.RemoveLast();
	expect(drawing.Count()).toBe(0);
});

it('Points devuelve una copia', () => {
	const drawing = new PolylineDrawing('LINE');
	drawing.AddPoint(pointAt(1));
	drawing.Points().push(pointAt(9));
	expect(drawing.Count()).toBe(1);
});

it('un tipo desconocido es un error', () => {
	let message = '';
	try {
		new PolylineDrawing('CIRCLE');
	} catch (error) {
		message = error.message;
	}
	expect(message).toBe('Tipo de dibujo desconocido: CIRCLE');
});
