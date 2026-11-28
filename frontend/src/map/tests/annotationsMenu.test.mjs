import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import Toolbar from '@/map/components/widgets/summary/toolbar.vue';
import AnnotationsLogin from '@/map/components/popups/annotationsLogin.vue';
import authentication from '@/common/js/authentication';

function mount(options) {
	setupWindow();
	const modes = [];
	window.SegMap.SetSelectionMode = function (mode) { modes.push(mode); };
	const popups = { shown: 0 };
	window.Popups = { AnnotationsLogin: { show() { popups.shown++; } } };
	const toolbarStates = {
		history: { CanUndo: false, CanRedo: false, UndoLabel: 'Deshacer', RedoLabel: 'Rehacer' }, selectionMode: options.selectionMode || 'PAN',
		annotationsPanelOpen: !!options.panelOpen, leftPanelVisible: !!options.panelOpen
	};
	const panel = mountLite(Toolbar, {
		props: {
			toolbarStates: toolbarStates,
			config: { UseAnnotations: true },
			user: { Logged: options.logged },
			work: { Current: null },
			frame: { Zoom: 12 },
			metrics: []
		}
	});
	return { panel: panel, modes: modes, popups: popups };
}

describe('toolbar: menú «Anotaciones»');

it('ofrece primero «Anotaciones», después las herramientas por su acción con la línea al final y «Guardar vista»', () => {
	const ctx = mount({ logged: true });
	const items = ctx.panel.annotationItems.filter(function (item) { return !item.separator; });
	expect(items.map(function (item) { return item.label; })).toEqual(['Anotaciones', 'Comentar', 'Agregar marcador', 'Agregar zona', 'Dibujar línea', 'Guardar vista']);
	expect(items.map(function (item) { return item.key; })).toEqual(['ANNOTATIONS', 'COMMENT', 'MARKER', 'POLYGON', 'LINE', 'VIEW']);
	expect(items.slice(1).every(function (item) { return !!item.icon; })).toBeTruthy();
});

it('«Guardar vista» va debajo de las demás opciones, separada por un separador', () => {
	const items = mount({ logged: true }).panel.annotationItems;
	expect(items[items.length - 2].separator).toBe(true);
	expect(items[items.length - 1].key).toBe('VIEW');
});

it('el botón y la opción «Anotaciones» llevan el ícono de nota adhesiva, esté o no abierto el panel', () => {
	expect(mount({ logged: true }).panel.annotationItems[0].icon).toBe('fas fa-sticky-note');
	expect(mount({ logged: true, panelOpen: true }).panel.annotationItems[0].icon).toBe('fas fa-sticky-note');
	expect(mount({ logged: true }).panel.annotationsIcon).toBe('fas fa-sticky-note');
});

it('con sesión, «Guardar vista» pide los datos de la vista y no activa ningún modo de dibujo', () => {
	const ctx = mount({ logged: true });
	let saved = 0;
	window.SegMap.Annotations = { SaveView() { saved++; return Promise.resolve(null); } };
	ctx.panel.annotationSelected({ key: 'VIEW' });
	expect(saved).toBe(1);
	expect(ctx.modes).toEqual([]);
});

it('sin sesión, «Guardar vista» abre el aviso de inicio de sesión', () => {
	const ctx = mount({ logged: false });
	let saved = 0;
	window.SegMap.Annotations = { SaveView() { saved++; return Promise.resolve(null); } };
	ctx.panel.annotationSelected({ key: 'VIEW' });
	expect(ctx.popups.shown).toBe(1);
	expect(saved).toBe(0);
});

it('con sesión y el panel cerrado, «Anotaciones» abre el panel y no activa ningún modo de dibujo', () => {
	const ctx = mount({ logged: true });
	let opened = 0;
	window.SegMap.Annotations = { ShowPanel() { opened++; return Promise.resolve(); } };
	ctx.panel.annotationSelected({ key: 'ANNOTATIONS' });
	expect(opened).toBe(1);
	expect(ctx.modes).toEqual([]);
});

it('con el panel abierto, «Anotaciones» lo cierra', () => {
	const ctx = mount({ logged: true, panelOpen: true });
	let hidden = 0;
	window.SegMap.Annotations = { HidePanel() { hidden++; } };
	ctx.panel.annotationSelected({ key: 'ANNOTATIONS' });
	expect(hidden).toBe(1);
});

it('sin sesión, «Anotaciones» abre el aviso de inicio de sesión', () => {
	const ctx = mount({ logged: false });
	ctx.panel.annotationSelected({ key: 'ANNOTATIONS' });
	expect(ctx.popups.shown).toBe(1);
});

it('las herramientas de dibujo ya no están entre los botones sueltos: queda solo la selección de zona', () => {
	const ctx = mount({ logged: true });
	expect(ctx.panel.selectionModes.map(function (mode) { return mode.Action; })).toEqual(['BUFFER']);
});

it('con una sesión iniciada, elegir una herramienta activa el modo de dibujo', () => {
	const ctx = mount({ logged: true });
	ctx.panel.annotationSelected({ key: 'POLYGON' });
	expect(ctx.modes).toEqual(['POLYGON']);
	expect(ctx.popups.shown).toBe(0);
});

it('sin sesión, elegir una herramienta abre el aviso de inicio de sesión y no activa el dibujo', () => {
	const ctx = mount({ logged: false });
	ctx.panel.annotationSelected({ key: 'MARKER' });
	expect(ctx.popups.shown).toBe(1);
	expect(ctx.modes).toEqual([]);
});

it('con una herramienta activa, el menú ofrece dejar de anotar y el botón figura seleccionado', () => {
	const idle = mount({ logged: true });
	expect(idle.panel.isAnnotationModeActive).toBe(false);
	expect(idle.panel.annotationItems).toHaveLength(8);
	const drawing = mount({ logged: true, selectionMode: 'LINE' });
	expect(drawing.panel.isAnnotationModeActive).toBe(true);
	const last = drawing.panel.annotationItems[drawing.panel.annotationItems.length - 1];
	expect(last.key).toBe('PAN');
	expect(last.label).toBe('Dejar de anotar');
});

describe('annotationsLogin: aviso de inicio de sesión');

it('ingresar y registrarse llevan a la autenticación, y no hay botón para cancelar', () => {
	setupWindow();
	const calls = [];
	authentication.redirectLogin = function () { calls.push('login'); };
	authentication.redirectRegister = function () { calls.push('register'); };
	const popup = mountLite(AnnotationsLogin, {});
	popup.$refs = { dialog: { show() { calls.push('show'); }, close() { calls.push('close'); } } };
	popup.show();
	popup.login();
	popup.register();
	expect(calls).toEqual(['show', 'login', 'register']);
	expect(popup.close === undefined).toBeTruthy();
});
