import { describe, it, expect } from './_harness.mjs';
import AnnotationItemsView from '@/map/classes/AnnotationItemsView';

function makeItems() {
	return [
		{ Id: 1, Name: 'Escuela sin rampa' },
		{ Id: 2, Name: 'Entrada lateral' },
		{ Id: 3, Name: 'Manzana a relevar' },
		{ Id: 4, Name: 'Escuela rural lejana' }
	];
}

describe('AnnotationItemsView: listado');

it('lista todos los elementos, estén o no en la vista del mapa', () => {
	const view = new AnnotationItemsView(makeItems());
	const result = view.Filter({});
	expect(result.Items.map(function (i) { return i.Id; })).toEqual([1, 2, 3, 4]);
	expect(result.Total).toBe(4);
	expect(result.Searching).toBe(false);
});

describe('AnnotationItemsView: búsqueda');

it('busca en todos los elementos, sin importar los acentos ni las mayúsculas', () => {
	const view = new AnnotationItemsView(makeItems());
	const result = view.Filter({ Query: 'ESCUELA' });
	expect(result.Items.map(function (i) { return i.Id; })).toEqual([1, 4]);
	expect(result.Searching).toBe(true);
	const accents = new AnnotationItemsView([{ Id: 9, Name: 'Dirección desactualizada' }]);
	expect(accents.Filter({ Query: 'direccion' }).Items).toHaveLength(1);
});

it('una búsqueda en blanco no cuenta como búsqueda', () => {
	const view = new AnnotationItemsView(makeItems());
	expect(view.Filter({ Query: '   ' }).Searching).toBe(false);
});

describe('AnnotationItemsView: texto del pie');

it('informa la cantidad de elementos', () => {
	const view = new AnnotationItemsView(makeItems());
	expect(view.FooterText(view.Filter({}))).toBe('4 elementos');
});

it('usa el singular con un solo elemento o resultado', () => {
	const view = new AnnotationItemsView([{ Id: 1, Name: 'Uno' }]);
	expect(view.FooterText(view.Filter({}))).toBe('1 elemento');
	expect(view.FooterText(view.Filter({ Query: 'uno' }))).toBe('1 resultado');
});

it('en una búsqueda informa resultados', () => {
	const view = new AnnotationItemsView(makeItems());
	expect(view.FooterText(view.Filter({ Query: 'escuela' }))).toBe('2 resultados');
});

describe('AnnotationItemsView: estados de los recibidos');

function makeReceived() {
	return [
		{ Id: 1, Name: 'A', Status: 'new' },
		{ Id: 2, Name: 'B', Status: 'new' },
		{ Id: 3, Name: 'C', Status: 'seen' },
		{ Id: 4, Name: 'D', Status: 'done' }
	];
}

it('cuenta por estado para los botones de filtro', () => {
	const counts = new AnnotationItemsView(makeReceived()).StatusCounts();
	expect(counts).toEqual({ all: 4, new: 2, seen: 1, done: 1 });
});

it('filtra por estado', () => {
	const view = new AnnotationItemsView(makeReceived());
	expect(view.Filter({ Status: 'new' }).Items).toHaveLength(2);
	const done = view.Filter({ Status: 'done' });
	expect(done.Items).toHaveLength(1);
	expect(view.FooterText(done)).toBe('1 elemento');
});

it('«Todos» no filtra por estado', () => {
	const view = new AnnotationItemsView(makeReceived());
	expect(view.Filter({ Status: 'all' }).Items).toHaveLength(4);
});

it('desde cada estado se puede pasar a los otros dos', () => {
	expect(AnnotationItemsView.StatusTargets('new')).toEqual(['seen', 'done']);
	expect(AnnotationItemsView.StatusTargets('seen')).toEqual(['new', 'done']);
	expect(AnnotationItemsView.StatusTargets('done')).toEqual(['new', 'seen']);
});

it('los rótulos de los estados y de las acciones están definidos', () => {
	expect(AnnotationItemsView.STATUS_LABELS.seen).toBe('Visto');
	expect(AnnotationItemsView.STATUS_ACTION_LABELS.done).toBe('Marcar como resuelto');
	expect(AnnotationItemsView.STATUS_FILTER_LABELS.new).toBe('Nuevos');
});
