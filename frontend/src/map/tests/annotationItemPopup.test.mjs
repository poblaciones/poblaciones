import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import AnnotationItem from '@/map/components/popups/annotationItem.vue';
import AnnotationLists from '@/map/classes/AnnotationLists';

function makeLists() {
	return new AnnotationLists([
		{ Id: 1, Name: 'Relevamiento', Role: 'owner', Type: 'MARKER' },
		{ Id: 2, Name: 'Mis marcadores', Role: 'owner', Type: 'MARKER' },
		{ Id: 3, Name: 'De solo lectura', Role: 'view', Type: 'MARKER' },
		{ Id: 4, Name: 'Mis zonas', Role: 'owner', Type: 'POLYGON' }
	]);
}

function open(element, lists, requestNewList) {
	setupWindow();
	const calls = [];
	const popup = mountLite(AnnotationItem, {});
	popup.$refs = { dialog: { show() { calls.push('show'); }, close() { calls.push('close'); } }, description: { focus() {}, select() {} } };
	const result = popup.show(element, lists, requestNewList);
	return { popup: popup, calls: calls, result: result };
}

describe('annotationItem: listas ofrecidas');

it('ofrece solo las listas editables del tipo del elemento, más «Nueva lista»', () => {
	const ctx = open({ Type: 'POLYGON', Description: '', DescriptionLong: '' }, makeLists());
	expect(ctx.popup.listOptions.map(function (o) { return o.Caption; })).toEqual(['Mis zonas', '+ Nueva lista']);
	const marker = open({ Type: 'MARKER', Description: '', DescriptionLong: '' }, makeLists());
	expect(marker.popup.listOptions.map(function (o) { return o.Caption; })).toEqual(['Relevamiento', 'Mis marcadores', '+ Nueva lista']);
});

it('viene elegida la última lista activa', () => {
	const lists = makeLists();
	lists.Activate(2);
	const ctx = open({ Type: 'MARKER', Description: '', DescriptionLong: '' }, lists);
	expect(ctx.popup.selectedList).toBe(2);
});

it('si la lista activa es de otro tipo, viene elegida una del tipo del elemento', () => {
	const lists = makeLists();
	lists.Activate(2);
	const ctx = open({ Type: 'POLYGON', Description: '', DescriptionLong: '' }, lists);
	expect(ctx.popup.selectedList).toBe(4);
});

it('al editar conserva la lista del elemento', () => {
	const ctx = open({ Id: 7, Type: 'MARKER', Description: 'x', DescriptionLong: '', AnnotationId: 2 }, makeLists());
	expect(ctx.popup.selectedList).toBe(2);
	expect(ctx.popup.title).toBe('Editar');
});

it('un elemento con id temporal se agrega', () => {
	const ctx = open({ Id: 'temp-123', Type: 'MARKER', Description: '', DescriptionLong: '' }, makeLists());
	expect(ctx.popup.title).toBe('Agregar');
});

it('sin ninguna lista que admita el tipo, lo informa y la selección queda en «Nueva lista»', () => {
	const lists = new AnnotationLists([{ Id: 2, Name: 'Mis marcadores', Role: 'owner', Type: 'MARKER' }]);
	const ctx = open({ Type: 'POLYGON', Description: 'x', DescriptionLong: '' }, lists);
	expect(ctx.popup.noListAvailable).toBe(true);
	expect(ctx.popup.selectedList).toBe('NEW');
});

describe('annotationItem: guardar');

it('exige un título', () => {
	const ctx = open({ Type: 'MARKER', Description: '   ', DescriptionLong: '' }, makeLists());
	ctx.popup.onSave();
	expect(ctx.popup.titleMissing).toBe(true);
	expect(ctx.calls).toEqual(['show']);
});

it('guarda título, comentario y lista en el elemento, recuerda la lista como activa y cierra', () => {
	const lists = makeLists();
	const element = { Type: 'MARKER', Description: '', DescriptionLong: '' };
	const ctx = open(element, lists);
	ctx.popup.element.Description = '  Escuela sin rampa  ';
	ctx.popup.element.DescriptionLong = 'Tres escalones.';
	ctx.popup.selectedList = 2;
	let saved = null;
	ctx.result.then(function (value) { saved = value; });
	ctx.popup.onSave();
	expect(element.Description).toBe('Escuela sin rampa');
	expect(element.DescriptionLong).toBe('Tres escalones.');
	expect(element.AnnotationId).toBe(2);
	expect(lists.Active().Id).toBe(2);
	expect(ctx.calls).toEqual(['show', 'close']);
	return ctx.result.then(function () {
		expect(saved).toBe(element);
	});
});

it('cancelar cierra sin modificar el elemento', () => {
	const element = { Type: 'MARKER', Description: 'original', DescriptionLong: '' };
	const ctx = open(element, makeLists());
	ctx.popup.element.Description = 'cambiado';
	ctx.popup.onCancel();
	expect(element.Description).toBe('original');
	expect(ctx.calls).toEqual(['show', 'close']);
});

describe('annotationItem: nueva lista');

it('elegir «Nueva lista» pide crearla y, si se crea, queda elegida', () => {
	const lists = makeLists();
	const created = { Id: 9, Name: 'Zona sur', Role: 'owner' };
	const ctx = open({ Type: 'MARKER', Description: 'x', DescriptionLong: '' }, lists, function () { return Promise.resolve(created); });
	ctx.popup.selectedList = 'NEW';
	ctx.popup.listChanged();
	return Promise.resolve().then(function () {
		expect(ctx.popup.selectedList).toBe(9);
		expect(lists.Find(9)).toBe(created);
	});
});

it('si se cancela la creación, vuelve a la lista anterior', () => {
	const lists = makeLists();
	const ctx = open({ Type: 'MARKER', Description: 'x', DescriptionLong: '' }, lists, function () { return Promise.resolve(null); });
	ctx.popup.selectedList = 'NEW';
	ctx.popup.listChanged();
	return Promise.resolve().then(function () {
		expect(ctx.popup.selectedList).toBe(1);
		expect(lists.lists).toHaveLength(4);
	});
});

describe('annotationItem: elemento recibido (sin listas)');

it('al editar un recibido no ofrece listas ni exige elegir una', () => {
	const element = { Id: 5, Type: 'MARKER', Description: 'Original', DescriptionLong: '' };
	const ctx = open(element, null, null);
	expect(ctx.popup.title).toBe('Editar');
	expect(ctx.popup.selectedList).toBeNull();
	expect(ctx.popup.listOptions).toEqual([]);
});

it('guarda título y comentario del recibido sin tocar ninguna lista', () => {
	const element = { Id: 5, Type: 'MARKER', Description: 'Original', DescriptionLong: '' };
	const ctx = open(element, null, null);
	ctx.popup.element.Description = 'Corregido';
	ctx.popup.element.DescriptionLong = 'Detalle';
	ctx.popup.onSave();
	expect(element.Description).toBe('Corregido');
	expect(element.DescriptionLong).toBe('Detalle');
	expect(element.AnnotationId === undefined).toBe(true);
	expect(ctx.calls).toEqual(['show', 'close']);
});
