import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import Toolbar from '@/map/components/widgets/summary/toolbar.vue';
import err from '@/common/framework/err';

function mount(options) {
	setupWindow();
	const modes = [];
	window.SegMap.SetSelectionMode = function (mode) { modes.push(mode); };
	const toolbarStates = {
		history: { CanUndo: false, CanRedo: false, UndoLabel: 'Deshacer', RedoLabel: 'Rehacer' },
		selectionMode: options.selectionMode || 'PAN',
		annotationDestination: options.destination || 'LIST'
	};
	const panel = mountLite(Toolbar, {
		props: {
			toolbarStates: toolbarStates,
			config: { UseAnnotations: true },
			user: { Logged: !!options.logged },
			work: { Current: options.work },
			frame: { Zoom: 12 },
			metrics: []
		}
	});
	return { panel: panel, modes: modes, toolbarStates: toolbarStates };
}

function workWith(reception, canEdit) {
	return { Reception: reception, CanEdit: canEdit };
}

describe('toolbar: botón «Comentar»');

it('no aparece si la cartografía no tiene recepción o la tiene deshabilitada', () => {
	expect(mount({ work: null }).panel.reception.ButtonVisible()).toBe(false);
	expect(mount({ work: workWith(undefined, false) }).panel.reception.ButtonVisible()).toBe(false);
	expect(mount({ work: workWith({ Enabled: false, Types: ['MARKER'] }, false) }).panel.reception.ButtonVisible()).toBe(false);
});

it('con recepción habilitada ofrece solo los tipos habilitados', () => {
	const ctx = mount({ work: workWith({ Enabled: true, Types: ['COMMENT', 'MARKER'] }, false) });
	expect(ctx.panel.reception.ButtonVisible()).toBe(true);
	expect(ctx.panel.receptionItems.map(function (item) { return item.label; })).toEqual(['Comentar', 'Agregar marcador']);
});

it('quien administra la cartografía suma «Ver elementos recibidos»; el resto de las personas no', () => {
	const admin = mount({ work: workWith({ Enabled: true, Types: ['MARKER'] }, true) });
	const last = admin.panel.receptionItems[admin.panel.receptionItems.length - 1];
	expect(last.key).toBe('RECEIVED');
	expect(last.label).toBe('Ver elementos recibidos');
	const visitor = mount({ work: workWith({ Enabled: true, Types: ['MARKER'] }, false) });
	expect(visitor.panel.receptionItems.map(function (item) { return item.key; })).toEqual(['MARKER']);
});

it('funciona sin sesión: elegir un tipo activa el dibujo con destino en el buzón y no abre el aviso de login', () => {
	const ctx = mount({ logged: false, work: workWith({ Enabled: true, Types: ['MARKER'] }, false) });
	window.Popups = { AnnotationsLogin: { show() { throw new Error('no debería pedir sesión'); } } };
	ctx.panel.receptionSelected({ key: 'MARKER' });
	expect(ctx.modes).toEqual(['MARKER']);
	expect(ctx.toolbarStates.annotationDestination).toBe('RECEPTION');
});

it('«Ver elementos recibidos» abre el buzón y no activa ningún dibujo', () => {
	const ctx = mount({ logged: true, work: workWith({ Enabled: true, Types: ['MARKER'] }, true) });
	let opened = 0;
	window.SegMap.Annotations = { ShowReceived() { opened++; return Promise.resolve(); } };
	ctx.panel.receptionSelected({ key: 'RECEIVED' });
	expect(opened).toBe(1);
	expect(ctx.modes).toEqual([]);
});

it('si el buzón no se puede cargar, se informa el error', () => {
	const ctx = mount({ logged: true, work: workWith({ Enabled: true, Types: ['MARKER'] }, true) });
	window.SegMap.Annotations = { ShowReceived() { return Promise.reject(new Error('403')); } };
	err.calls.length = 0;
	ctx.panel.receptionSelected({ key: 'RECEIVED' });
	return Promise.resolve().then(function () {}).then(function () {
		expect(err.calls).toHaveLength(1);
		expect(err.calls[0].code).toBe('GetReceivedItems');
	});
});

it('con un dibujo hacia el buzón, el botón Comentar figura seleccionado y no el lápiz', () => {
	const ctx = mount({ logged: true, selectionMode: 'MARKER', destination: 'RECEPTION', work: workWith({ Enabled: true, Types: ['MARKER'] }, false) });
	expect(ctx.panel.isReceptionModeActive).toBe(true);
	expect(ctx.panel.isListModeActive).toBe(false);
	const last = ctx.panel.receptionItems[ctx.panel.receptionItems.length - 1];
	expect(last.label).toBe('Dejar de comentar');
	expect(ctx.panel.annotationItems).toHaveLength(8);
});

it('un dibujo hacia una lista deja seleccionado el lápiz y no Comentar', () => {
	const ctx = mount({ logged: true, selectionMode: 'LINE', destination: 'LIST', work: workWith({ Enabled: true, Types: ['MARKER'] }, false) });
	expect(ctx.panel.isListModeActive).toBe(true);
	expect(ctx.panel.isReceptionModeActive).toBe(false);
});

it('elegir una herramienta del lápiz vuelve el destino a las listas', () => {
	const ctx = mount({ logged: true, destination: 'RECEPTION', work: workWith({ Enabled: true, Types: ['MARKER'] }, false) });
	window.Popups = { AnnotationsLogin: { show() {} } };
	ctx.panel.annotationSelected({ key: 'POLYGON' });
	expect(ctx.toolbarStates.annotationDestination).toBe('LIST');
	expect(ctx.modes).toEqual(['POLYGON']);
});
