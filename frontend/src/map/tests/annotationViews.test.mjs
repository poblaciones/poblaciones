import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import ActiveAnnotations from '@/map/classes/ActiveAnnotations';
import AnnotationLists from '@/map/classes/AnnotationLists';
import AnnotationsPanel from '@/map/components/widgets/annotations/annotationsPanel.vue';
import Host from '@/map/components/widgets/annotations/annotationsHost.vue';
import AnnotationItem from '@/map/components/popups/annotationItem.vue';
import err from '@/common/framework/err';

const VIEWS_LIST = { Id: 20, Name: 'Mis vistas', Color: '#43A047', Role: 'owner', Type: 'VIEW' };
const MARKERS_LIST = { Id: 1, Name: 'Relevamiento', Color: '#E53935', Role: 'owner', Type: 'MARKER' };

const VIEW_ITEM = { Id: 31, ListId: 20, Name: 'Vista en Escuelas', Type: 'VIEW', Description: 'Con el filtro rural', Url: '/map/12/#/@-34.6,-58.4,12z/l=5', Date: '25/11/2026', Envelope: null };

function annotationsWith(lists) {
	setupWindow();
	const drawn = { added: [], cleared: 0 };
	window.SegMap.MapsApi = { Annotations: { addElement(element) { drawn.added.push(element); }, clearElements() { drawn.cleared++; } } };
	window.SegMap.Work = { Current: null };
	window.SegMap.SaveRoute = { CurrentUrl() { return '/map/12/#/@-34.6,-58.4,12z/l=5'; } };
	const annotations = new ActiveAnnotations({});
	annotations.Lists = new AnnotationLists(lists);
	annotations.State.Lists = annotations.Lists;
	return { annotations: annotations, drawn: drawn };
}

describe('vistas: modelo del cliente');

it('un elemento de servidor sin geometría pasa a vista con su dirección y sin envolvente', () => {
	const item = ActiveAnnotations.ItemFromServer({
		Id: 31, ListId: 20, Type: 'VIEW', Caption: 'Vista en Escuelas', Description: 'Rural', Color: null, Geometry: null,
		Url: '/map/12/#/@1,2,3z', Created: '2026-11-25 10:00:00', Updated: '2026-11-25 10:00:00', AuthorName: 'Ana', AuthorEmail: 'a@x.org'
	});
	expect(item.Type).toBe('VIEW');
	expect(item.Url).toBe('/map/12/#/@1,2,3z');
	expect(item.Geometry).toEqual([]);
	expect(item.Envelope).toBe(null);
	expect(item.Description).toBe('Vista en Escuelas');
});

it('al enviarse, una vista lleva su dirección y no una geometría', () => {
	const data = ActiveAnnotations.ItemToServer({ Type: 'VIEW', Description: 'Mi vista', DescriptionLong: 'x', Color: null, Url: '/map/12/#/@1,2,3z', Geometry: [] });
	expect(data).toEqual({ Type: 'VIEW', Caption: 'Mi vista', Description: 'x', Color: null, Url: '/map/12/#/@1,2,3z' });
});

it('un marcador sigue enviándose con geometría y sin dirección', () => {
	const data = ActiveAnnotations.ItemToServer({ Type: 'MARKER', Description: 'M', DescriptionLong: '', Color: null, Geometry: [{ lat: 1, lng: 2 }] });
	expect(data.Geometry).toEqual({ type: 'Point', coordinates: [2, 1] });
	expect(data.Url).toBe(undefined);
});

it('la versión del panel conserva la dirección', () => {
	expect(ActiveAnnotations.PanelItem({ Id: 1, Type: 'VIEW', Url: '/map/1/' }).Url).toBe('/map/1/');
});

it('las vistas no se dibujan en el mapa: no tienen reflejo', () => {
	const ctx = annotationsWith([VIEWS_LIST, MARKERS_LIST]);
	ctx.annotations.elements[31] = { Id: 31, AnnotationId: 20, Type: 'VIEW', Geometry: [], Envelope: null };
	ctx.annotations.elements[32] = { Id: 32, AnnotationId: 1, Type: 'MARKER', Geometry: [{ lat: 1, lng: 2 }], Envelope: { Min: { Lat: 1, Lon: 2 }, Max: { Lat: 1, Lon: 2 } } };
	ctx.annotations.State.Visible = true;
	ctx.annotations.Redraw();
	expect(ctx.drawn.added.map(function (element) { return element.Id; })).toEqual([32]);
});

describe('vistas: guardar');

it('la vista nueva toma la dirección actual y, fuera de una cartografía, un título genérico', () => {
	const element = annotationsWith([VIEWS_LIST]).annotations.NewViewElement();
	expect(element.Type).toBe('VIEW');
	expect(element.Url).toBe('/map/12/#/@-34.6,-58.4,12z/l=5');
	expect(element.Description).toBe('Vista del mapa');
});

it('dentro de una cartografía, el título sugerido es «Vista en <título de la cartografía>»', () => {
	const ctx = annotationsWith([VIEWS_LIST]);
	window.SegMap.Work = { Current: { Id: 12, Metadata: { Name: 'Establecimientos educativos' } } };
	expect(ctx.annotations.NewViewElement().Description).toBe('Vista en Establecimientos educativos');
});

it('guardar vista pide los datos con las listas de vistas y guarda en la elegida', async () => {
	const ctx = annotationsWith([VIEWS_LIST, MARKERS_LIST]);
	let shown = null;
	window.Popups = { AnnotationItem: { show(element, lists) { shown = element; element.AnnotationId = 20; return Promise.resolve(element); } } };
	const sent = [];
	ctx.annotations.CreateItem = function (listId, element) {
		sent.push({ listId: listId, element: element });
		return Promise.resolve(ActiveAnnotations.ItemFromServer({ Id: 31, ListId: listId, Type: 'VIEW', Caption: element.Description, Geometry: null, Url: element.Url, Created: '2026-11-25 10:00:00', Updated: '2026-11-25 10:00:00' }));
	};
	const saved = await ctx.annotations.SaveView();
	expect(shown.Type).toBe('VIEW');
	expect(sent[0].listId).toBe(20);
	expect(saved.Url).toBe('/map/12/#/@-34.6,-58.4,12z/l=5');
	expect(ctx.annotations.State.Items.map(function (item) { return item.Id; })).toEqual([31]);
});

it('guardar vista no activa las anotaciones en el mapa ni lo redibuja', async () => {
	const ctx = annotationsWith([VIEWS_LIST]);
	window.Popups = { AnnotationItem: { show(element) { element.AnnotationId = 20; return Promise.resolve(element); } } };
	ctx.annotations.CreateItem = function (listId, element) {
		return Promise.resolve(ActiveAnnotations.ItemFromServer({ Id: 31, ListId: listId, Type: 'VIEW', Caption: 'x', Geometry: null, Url: element.Url }));
	};
	await ctx.annotations.SaveView();
	expect(ctx.annotations.State.Visible).toBe(false);
	expect(ctx.drawn.cleared).toBe(0);
});

it('guardar vista cancelado no guarda nada', async () => {
	const ctx = annotationsWith([VIEWS_LIST]);
	window.Popups = { AnnotationItem: { show() { return Promise.resolve(null); } } };
	let created = 0;
	ctx.annotations.CreateItem = function () { created++; return Promise.resolve(null); };
	expect(await ctx.annotations.SaveView()).toBe(null);
	expect(created).toBe(0);
});

it('sin una lista de vistas editable, se crea la lista por defecto «Mis vistas»', async () => {
	const ctx = annotationsWith([MARKERS_LIST]);
	const names = [];
	ctx.annotations.CreateList = function (list) {
		names.push(list.Name + '/' + list.Type);
		return Promise.resolve(Object.assign({ Id: 50, Role: 'owner' }, list));
	};
	await ctx.annotations.EnsureListForType('VIEW');
	expect(names).toEqual(['Mis vistas/VIEW']);
});

describe('vistas: popup de alta');

function openPopup(element, lists) {
	setupWindow();
	const popup = mountLite(AnnotationItem, {});
	popup.$refs = { dialog: { show() {}, close() {} }, description: { focus() {}, select() {} } };
	popup.show(element, lists, null);
	return popup;
}

it('al guardar una vista el popup se titula «Guardar vista» y el comentario se llama descripción', () => {
	const popup = openPopup({ Id: 'temp-view', Type: 'VIEW', Description: 'Vista del mapa', DescriptionLong: '', Url: '/map/1/' }, new AnnotationLists([VIEWS_LIST]));
	expect(popup.title).toBe('Guardar vista');
	expect(popup.isNew).toBe(true);
	expect(popup.commentLabel).toBe('Descripción');
	expect(popup.listOptions.map(function (o) { return o.Caption; })).toEqual(['Mis vistas', '+ Nueva lista']);
});

it('al editar una vista el popup se titula «Editar» y no ofrece lista', () => {
	const popup = openPopup({ Id: 31, AnnotationId: 20, Type: 'VIEW', Description: 'x', DescriptionLong: '', Url: '/map/1/' }, new AnnotationLists([VIEWS_LIST]));
	expect(popup.title).toBe('Editar');
	expect(popup.isNew).toBe(false);
});

it('un marcador sigue titulándose «Agregar»', () => {
	const popup = openPopup({ Id: 'temp-1', Type: 'MARKER', Description: '', DescriptionLong: '' }, new AnnotationLists([MARKERS_LIST]));
	expect(popup.title).toBe('Agregar');
	expect(popup.commentLabel).toBe('Comentario');
});

describe('vistas: panel');

function mountPanel() {
	setupWindow();
	const lists = new AnnotationLists([VIEWS_LIST, MARKERS_LIST]);
	lists.Activate(20);
	const panel = mountLite(AnnotationsPanel, { props: { mode: 'annotations', lists: lists, items: [VIEW_ITEM] } });
	return panel;
}

it('la ficha de una vista ofrece «Ir a la vista» y no «Ver en el mapa» ni editar la ubicación', () => {
	const panel = mountPanel();
	panel.selectedId = 31;
	expect(panel.isViewSelected).toBe(true);
	expect(panel.goToLabel).toBe('Ir a la vista');
	expect(panel.canEditShape).toBe(false);
	expect(panel.canReply).toBe(false);
});

it('«Ir a la vista» pide restituirla y no centra el mapa', () => {
	const panel = mountPanel();
	panel.selectedId = 31;
	const events = [];
	panel.$emit = function (name, payload) { events.push([name, payload && payload.Id]); };
	panel.goToSelected();
	expect(events).toEqual([['goToView', 31]]);
});

it('en una lista de marcadores, el botón principal sigue siendo «Ver en el mapa»', () => {
	setupWindow();
	const lists = new AnnotationLists([VIEWS_LIST, MARKERS_LIST]);
	lists.Activate(1);
	const marker = { Id: 1, ListId: 1, Name: 'Escuela', Type: 'MARKER', Description: 'd', Envelope: { Min: { Lat: 1, Lon: 2 }, Max: { Lat: 1, Lon: 2 } } };
	const panel = mountLite(AnnotationsPanel, { props: { mode: 'annotations', lists: lists, items: [marker] } });
	panel.selectedId = 1;
	expect(panel.goToLabel).toBe('Ver en el mapa');
	expect(panel.canEditShape).toBe(true);
});

it('la fila de una vista lleva el ícono de favorito con el color de la lista', () => {
	const panel = mountPanel();
	expect(panel.rows[0].iconClass).toBe('fas fa-bookmark');
	expect(panel.rows[0].color).toBe('#43A047');
});

it('el menú de una lista de vistas no ofrece descargar ni importar', () => {
	const keys = mountPanel().moreItems.filter(function (item) { return !item.separator; }).map(function (item) { return item.key; });
	expect(keys).toEqual(['configure', 'delete']);
});

it('la pelotita de una lista de vistas no alterna la visibilidad: no se muestran en el mapa', () => {
	const panel = mountPanel();
	expect(panel.reflectsOnMap(VIEWS_LIST)).toBe(false);
	expect(panel.visibilityTitle(VIEWS_LIST)).toBe('Las vistas no se muestran en el mapa');
	expect(panel.isHidden(VIEWS_LIST)).toBe(false);
	expect(panel.reflectsOnMap(MARKERS_LIST)).toBe(true);
});

describe('vistas: anfitrión del panel');

function mountHost() {
	setupWindow();
	const calls = [];
	const lists = new AnnotationLists([VIEWS_LIST]);
	window.SegMap.Annotations = {
		Lists: lists,
		State: { Lists: lists, Items: [], HiddenListIds: [], Visible: true, Focus: { Id: null, Seq: 0 } },
		RestoreView(item) { calls.push('restore ' + item.Id); },
		OpenView(item) { calls.push('open ' + item.Id); }
	};
	const confirmations = [];
	window.Popups = { ConfirmAction: { show(options) { confirmations.push(options); return Promise.resolve(options.answer !== false); } } };
	const host = mountLite(Host, {});
	err.calls.length = 0;
	return { host: host, calls: calls, confirmations: confirmations };
}

it('ir a la vista pide confirmación antes de restituirla y avisa qué se pierde', async () => {
	const ctx = mountHost();
	await ctx.host.goToView(VIEW_ITEM);
	expect(ctx.confirmations).toHaveLength(1);
	expect(ctx.confirmations[0].confirmText).toBe('Ir a la vista');
	expect(ctx.confirmations[0].text.indexOf('indicadores') !== -1).toBe(true);
	expect(ctx.confirmations[0].text.indexOf('selección') !== -1).toBe(true);
	expect(ctx.calls).toEqual(['restore 31']);
});

it('si se cancela la confirmación, la vista no se restituye', async () => {
	const ctx = mountHost();
	window.Popups.ConfirmAction.show = function (options) { ctx.confirmations.push(options); return Promise.resolve(false); };
	await ctx.host.goToView(VIEW_ITEM);
	expect(ctx.calls).toEqual([]);
});

it('abrir usa la pestaña nueva sin pedir confirmación', () => {
	const ctx = mountHost();
	ctx.host.openView(VIEW_ITEM);
	expect(ctx.confirmations).toHaveLength(0);
	expect(ctx.calls).toEqual(['open 31']);
});

describe('vistas: Enter en el popup de alta');

function enter(options) {
	let prevented = 0;
	return { ctrlKey: !!options.ctrl, metaKey: false, shiftKey: !!options.shift, preventDefault() { prevented++; }, prevented: function () { return prevented; } };
}

it('en la descripción de una vista, Enter guarda', () => {
	const popup = openPopup({ Id: 'temp-view', Type: 'VIEW', Description: 'Vista del mapa', DescriptionLong: 'x', Url: '/map/1/' }, new AnnotationLists([VIEWS_LIST]));
	let closed = null;
	popup.closePromise = function (value) { closed = value; };
	const event = enter({});
	popup.commentEnter(event);
	expect(event.prevented()).toBe(1);
	expect(closed !== null).toBe(true);
});

it('en la descripción de una vista, Mayús+Enter agrega una línea y no guarda', () => {
	const popup = openPopup({ Id: 'temp-view', Type: 'VIEW', Description: 'Vista del mapa', DescriptionLong: 'x', Url: '/map/1/' }, new AnnotationLists([VIEWS_LIST]));
	let closed = null;
	popup.closePromise = function (value) { closed = value; };
	const event = enter({ shift: true });
	popup.commentEnter(event);
	expect(event.prevented()).toBe(0);
	expect(closed).toBe(null);
});

it('en el comentario de un marcador, Enter agrega una línea y Ctrl+Enter guarda', () => {
	const popup = openPopup({ Id: 'temp-1', Type: 'MARKER', Description: 'M', DescriptionLong: 'x' }, new AnnotationLists([MARKERS_LIST]));
	let closed = null;
	popup.closePromise = function (value) { closed = value; };
	const plain = enter({});
	popup.commentEnter(plain);
	expect(plain.prevented()).toBe(0);
	expect(closed).toBe(null);
	const withCtrl = enter({ ctrl: true });
	popup.commentEnter(withCtrl);
	expect(withCtrl.prevented()).toBe(1);
	expect(closed !== null).toBe(true);
});
