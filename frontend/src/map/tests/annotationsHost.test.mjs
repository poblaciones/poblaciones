import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import Host from '@/map/components/widgets/annotations/annotationsHost.vue';
import ActiveAnnotations from '@/map/classes/ActiveAnnotations';
import AnnotationLists from '@/map/classes/AnnotationLists';
import err from '@/common/framework/err';

const LIST = { Id: 7, Name: 'Relevamiento', Role: 'owner', Type: 'MARKER', WorkId: null };

function resolved(value) {
	return Promise.resolve(value);
}

// Doble de SegMap.Annotations: registra cada llamada que el host le hace.
function fakeAnnotations(overrides) {
	const calls = [];
	const record = function (name, result) {
		return function () {
			calls.push({ name: name, args: Array.prototype.slice.call(arguments) });
			return result;
		};
	};
	const lists = new AnnotationLists([LIST]);
	const annotations = {
		calls: calls,
		Lists: lists,
		State: { Lists: lists, Items: [], HiddenListIds: [], Visible: true, Focus: { Id: 3, Seq: 5 } },
		SetVisible: record('SetVisible'),
		HidePanel: record('HidePanel'),
		ToggleListVisibility: record('ToggleListVisibility'),
		OpenWorkOfList: record('OpenWorkOfList'),
		RequestNewList: record('RequestNewList', resolved({ Id: 9, Name: 'Nueva', Type: 'MARKER' })),
		LoadList: record('LoadList', resolved({ Id: 7, Name: 'Relevamiento', Type: 'MARKER', Permissions: [] })),
		ListConfigOptions: function (list, settings) {
			calls.push({ name: 'ListConfigOptions', args: [list, settings] });
			return { list: list, currentWork: null, settings: settings };
		},
		UpdateList: record('UpdateList', resolved({ Id: 7, Name: 'Renombrada', Type: 'MARKER' })),
		ExportAndSave: record('ExportAndSave', resolved()),
		ShowImport: record('ShowImport', resolved(3)),
		ReloadList: record('ReloadList', resolved()),
		DeleteList: record('DeleteList', resolved()),
		StopViewingList: record('StopViewingList', resolved()),
		DropList: record('DropList'),
		DeleteItem: record('DeleteItem', resolved()),
		UpdateItem: record('UpdateItem', resolved({ Id: 11, Description: 'Editado' })),
		FindElement: function (id) { return { Id: id, AnnotationId: 7, Type: 'MARKER', Description: 'Original' }; },
		Repermission: record('Repermission'),
		Forget: record('Forget'),
		Redraw: record('Redraw')
	};
	return Object.assign(annotations, overrides || {});
}

function mount(options) {
	setupWindow();
	const settings = options || {};
	const annotations = fakeAnnotations(settings.annotations);
	window.SegMap.Annotations = annotations;
	window.SegMap.Work = { Current: settings.work || null };
	const events = [];
	window.SegMap.SetCenter = function (coord) { events.push({ name: 'SetCenter', coord: coord }); };
	window.SegMap.MapsApi = {
		FitEnvelope(envelope) { events.push({ name: 'FitEnvelope', envelope: envelope }); },
		Annotations: {
			clearSelection() { events.push({ name: 'clearSelection' }); },
			selectElement(id) { events.push({ name: 'selectElement', id: id }); }
		}
	};
	window.Panels = { Left: { doClose(e, id) { events.push({ name: 'doClose', id: id }); } } };
	const confirmations = [];
	window.Popups = Object.assign({
		ConfirmAction: {
			show(options) {
				confirmations.push(options);
				return resolved(settings.confirm !== false);
			}
		},
		ListConfig: { show() { return resolved({ Name: 'Renombrada', Type: 'MARKER', WorkId: null, Permissions: [] }); } },
		ExportItems: { show() { return resolved('kml'); } },
		AnnotationItem: { show(element) { element.Description = 'Editado'; return resolved(element); } }
	}, settings.popups || {});
	const host = mountLite(Host, {});
	err.calls.length = 0;
	return { host: host, annotations: annotations, events: events, confirmations: confirmations };
}

function callNames(ctx) {
	return ctx.annotations.calls.map(function (call) { return call.name; });
}

function eventNames(ctx) {
	return ctx.events.map(function (event) { return event.name; });
}

describe('annotationsHost: panel');

it('mientras está montado, el menú «Anotaciones» de la barra figura tildado', () => {
	const ctx = mount();
	window.SegMap.toolbarStates = { annotationsPanelOpen: false };
	Host.mounted.call(ctx.host);
	expect(window.SegMap.toolbarStates.annotationsPanelOpen).toBe(true);
	Host.beforeDestroy.call(ctx.host);
	expect(window.SegMap.toolbarStates.annotationsPanelOpen).toBe(false);
});

it('al desmontarse olvida el pedido de ficha, para no reabrirla la próxima vez', () => {
	const ctx = mount();
	window.SegMap.toolbarStates = {};
	Host.beforeDestroy.call(ctx.host);
	expect(ctx.annotations.State.Focus).toEqual({ Id: null, Seq: 5 });
});

it('cerrar con la X oculta las anotaciones y cierra el panel', () => {
	const ctx = mount();
	ctx.host.closePanel();
	expect(callNames(ctx)).toEqual(['HidePanel']);
});

it('la pelotita alterna la visibilidad de la lista', () => {
	const ctx = mount();
	ctx.host.toggleVisibility(LIST);
	expect(ctx.annotations.calls).toEqual([{ name: 'ToggleListVisibility', args: [LIST] }]);
});

describe('annotationsHost: listas');

it('elegir una lista de otra cartografía la activa y abre esa cartografía', () => {
	const ctx = mount({ work: { Id: 1, Metadata: { Name: 'A' } } });
	const other = { Id: 7, Name: 'Relevamiento', WorkId: 2 };
	ctx.host.selectList(other);
	expect(ctx.annotations.Lists.Active().Id).toBe(7);
	expect(ctx.annotations.calls).toEqual([{ name: 'OpenWorkOfList', args: [other, 2] }]);
});

it('elegir una lista de la cartografía abierta solo la activa', () => {
	const ctx = mount({ work: { Id: 2, Metadata: { Name: 'B' } } });
	ctx.host.selectList({ Id: 7, Name: 'Relevamiento', WorkId: 2 });
	expect(callNames(ctx)).toEqual([]);
});

it('una lista sin cartografía base se activa sin saltar', () => {
	const ctx = mount();
	ctx.host.selectList(LIST);
	expect(callNames(ctx)).toEqual([]);
	expect(ctx.annotations.Lists.Active().Id).toBe(7);
});

it('nueva lista: se agrega y queda activa', () => {
	const ctx = mount();
	return ctx.host.newList().then(function () {
		expect(ctx.annotations.Lists.lists.map(function (list) { return list.Id; })).toEqual([7, 9]);
		expect(ctx.annotations.Lists.Active().Id).toBe(9);
	});
});

it('nueva lista cancelada no cambia nada', () => {
	const ctx = mount({ annotations: { RequestNewList() { return resolved(null); } } });
	return ctx.host.newList().then(function () {
		expect(ctx.annotations.Lists.lists).toHaveLength(1);
	});
});

it('configurar: carga la lista completa, guarda y reemplaza la existente', () => {
	const ctx = mount();
	return ctx.host.configure(LIST).then(function () {
		expect(callNames(ctx)).toEqual(['LoadList', 'ListConfigOptions', 'UpdateList', 'Redraw']);
		const sent = ctx.annotations.calls[2].args[0];
		expect(sent.Id).toBe(7);
		expect(sent.Name).toBe('Renombrada');
		expect(ctx.annotations.Lists.lists[0].Name).toBe('Renombrada');
	});
});



it('configurar cancelado no guarda', () => {
	const ctx = mount({ popups: { ListConfig: { show() { return resolved(null); } } } });
	return ctx.host.configure(LIST).then(function () {
		expect(callNames(ctx)).toEqual(['LoadList', 'ListConfigOptions']);
		expect(ctx.annotations.Lists.lists[0].Name).toBe('Relevamiento');
	});
});

it('un error del servidor al configurar se informa en un diálogo', () => {
	const ctx = mount({ annotations: { UpdateList() { return Promise.reject(new Error('403')); } } });
	return ctx.host.configure(LIST).then(function () {
		expect(err.calls).toHaveLength(1);
		expect(err.calls[0].code).toBe('UpdateList');
		expect(err.calls[0].attempt).toBe('guardar la configuración de la lista');
	});
});

describe('annotationsHost: descarga e importación');

it('descargar exporta en el formato elegido', () => {
	const ctx = mount();
	return ctx.host.download(LIST).then(function () {
		expect(ctx.annotations.calls).toEqual([{ name: 'ExportAndSave', args: [7, 'kml'] }]);
	});
});

it('descargar cancelado no exporta', () => {
	const ctx = mount({ popups: { ExportItems: { show() { return resolved(null); } } } });
	return ctx.host.download(LIST).then(function () {
		expect(callNames(ctx)).toEqual([]);
	});
});

it('importar con elementos nuevos recarga la lista', () => {
	const ctx = mount();
	return ctx.host.importItems(LIST).then(function () {
		expect(callNames(ctx)).toEqual(['ShowImport', 'ReloadList']);
		expect(ctx.annotations.calls[1].args).toEqual([7]);
	});
});

it('importar sin elementos nuevos no recarga', () => {
	const ctx = mount({ annotations: { ShowImport() { return resolved(0); } } });
	return ctx.host.importItems(LIST).then(function () {
		expect(callNames(ctx)).toEqual([]);
	});
});

describe('annotationsHost: bajas con confirmación');

it('eliminar una lista pide confirmación y, al aceptarla, la borra', () => {
	const ctx = mount();
	return ctx.host.removeList(LIST).then(function () {
		expect(ctx.confirmations[0].title).toBe('Eliminar lista');
		expect(callNames(ctx)).toEqual(['DeleteList', 'DropList']);
		expect(ctx.annotations.calls[1].args).toEqual([7]);
	});
});

it('si no se acepta la confirmación, no se borra nada', () => {
	const ctx = mount({ confirm: false });
	return ctx.host.removeList(LIST).then(function () {
		expect(ctx.confirmations).toHaveLength(1);
		expect(callNames(ctx)).toEqual([]);
	});
});

it('dejar de ver una lista pide confirmación y la quita del cliente', () => {
	const ctx = mount();
	return ctx.host.stopViewing(LIST).then(function () {
		expect(ctx.confirmations[0].title).toBe('Dejar de ver la lista');
		expect(callNames(ctx)).toEqual(['StopViewingList', 'DropList']);
	});
});

it('eliminar un elemento pide confirmación y redibuja el mapa', () => {
	const ctx = mount();
	return ctx.host.removeItem({ Id: 11, Name: 'Escuela' }).then(function () {
		expect(ctx.confirmations[0].text).toBe('Se eliminará «Escuela».');
		expect(callNames(ctx)).toEqual(['DeleteItem', 'Forget', 'Redraw']);
		expect(ctx.annotations.calls[1].args).toEqual([11]);
	});
});

it('si el servidor rechaza la baja, se informa y el elemento sigue en el cliente', () => {
	const ctx = mount({ annotations: { DeleteItem() { return Promise.reject(new Error('500')); } } });
	return ctx.host.removeItem({ Id: 11, Name: 'Escuela' }).then(function () {
		expect(err.calls[0].code).toBe('DeleteItem');
		expect(callNames(ctx)).toEqual([]);
	});
});

describe('annotationsHost: elementos');

it('seleccionar un elemento limpia la selección anterior y marca el nuevo', () => {
	const ctx = mount();
	ctx.host.pick({ Id: 11 });
	expect(ctx.events).toEqual([{ name: 'clearSelection' }, { name: 'selectElement', id: 11 }]);
});

it('ir a un punto centra el mapa en él', () => {
	const ctx = mount();
	const point = { Lat: -34.6, Lon: -58.4 };
	ctx.host.goTo({ Id: 11, Envelope: { Min: point, Max: point } });
	expect(ctx.events).toEqual([{ name: 'SetCenter', coord: { Lat: -34.6, Lon: -58.4 } }]);
});

it('ir a una línea o polígono encuadra su envolvente', () => {
	const ctx = mount();
	const envelope = { Min: { Lat: 1, Lon: 2 }, Max: { Lat: 3, Lon: 4 } };
	ctx.host.goTo({ Id: 12, Envelope: envelope });
	expect(ctx.events).toEqual([{ name: 'FitEnvelope', envelope: envelope }]);
});

it('editar guarda el elemento, lo recuerda y redibuja', () => {
	const ctx = mount();
	return ctx.host.edit({ Id: 11 }).then(function () {
		expect(callNames(ctx)).toEqual(['UpdateItem', 'Repermission', 'Redraw']);
		expect(ctx.annotations.calls[0].args[0].Description).toBe('Editado');
	});
});

it('editar no modifica el elemento guardado hasta que el servidor responde', () => {
	const stored = { Id: 11, AnnotationId: 7, Type: 'MARKER', Description: 'Original' };
	const ctx = mount({ annotations: { FindElement() { return stored; } } });
	return ctx.host.edit({ Id: 11 }).then(function () {
		expect(stored.Description).toBe('Original');
	});
});

it('editar cancelado no llama al servidor', () => {
	const ctx = mount({ popups: { AnnotationItem: { show() { return resolved(null); } } } });
	return ctx.host.edit({ Id: 11 }).then(function () {
		expect(callNames(ctx)).toEqual([]);
	});
});

describe('annotationsHost: buzón de recibidos');

const RECEIVED = { Id: 31, Name: 'Falta una calle', Status: 'new' };

function receivedMount(overrides) {
	const ctx = mount({
		annotations: Object.assign({
			FindReceived: function (id) { return { Id: id, Type: 'COMMENT', Description: 'Falta una calle', DescriptionLong: '' }; },
			RepermissionReceived: function () { ctx.annotations.calls.push({ name: 'RepermissionReceived', args: [].slice.call(arguments) }); },
			ForgetReceived: function () { ctx.annotations.calls.push({ name: 'ForgetReceived', args: [].slice.call(arguments) }); },
			UpdateReceivedItem: function (element) { ctx.annotations.calls.push({ name: 'UpdateReceivedItem', args: [element] }); return resolved(element); },
			DeleteReceivedItem: function () { ctx.annotations.calls.push({ name: 'DeleteReceivedItem', args: [].slice.call(arguments) }); return resolved(); },
			SetReceivedStatus: function (id, status) {
				ctx.annotations.calls.push({ name: 'SetReceivedStatus', args: [id, status] });
				return resolved({ Id: id, Status: status });
			},
			ExportReceivedAndSave: function (format) { ctx.annotations.calls.push({ name: 'ExportReceivedAndSave', args: [format] }); return resolved(); }
		}, overrides || {})
	});
	ctx.annotations.State.Mode = 'received';
	ctx.annotations.State.Received = [RECEIVED];
	return ctx;
}

it('en modo recibidos el panel muestra los recibidos y no los elementos de las listas', () => {
	const ctx = receivedMount();
	ctx.annotations.State.Items = [{ Id: 1 }];
	expect(ctx.host.isReceived).toBe(true);
	expect(ctx.host.panelItems).toEqual([RECEIVED]);
});

it('en modo anotaciones el panel muestra los elementos de las listas', () => {
	const ctx = mount();
	ctx.annotations.State.Mode = 'annotations';
	ctx.annotations.State.Items = [{ Id: 1 }];
	expect(ctx.host.panelItems).toEqual([{ Id: 1 }]);
});

it('cambiar el estado lo guarda y actualiza el recibido sin tocar el mapa', () => {
	const ctx = receivedMount();
	return ctx.host.changeStatus({ item: RECEIVED, status: 'seen' }).then(function () {
		expect(callNames(ctx)).toEqual(['SetReceivedStatus', 'RepermissionReceived']);
		expect(ctx.annotations.calls[0].args).toEqual([31, 'seen']);
	});
});

it('un error al cambiar el estado se informa', () => {
	const ctx = receivedMount({ SetReceivedStatus() { return Promise.reject(new Error('403')); } });
	return ctx.host.changeStatus({ item: RECEIVED, status: 'seen' }).then(function () {
		expect(err.calls[0].code).toBe('SetReceivedStatus');
	});
});

it('editar un recibido abre el popup sin listas, guarda y redibuja', () => {
	let shownWith = null;
	const ctx = receivedMount();
	window.Popups.AnnotationItem = { show(element, lists, requestNewList) { shownWith = { lists: lists, requestNewList: requestNewList }; element.Description = 'Corregido'; return resolved(element); } };
	return ctx.host.edit(RECEIVED).then(function () {
		expect(shownWith).toEqual({ lists: null, requestNewList: null });
		expect(callNames(ctx)).toEqual(['UpdateReceivedItem', 'RepermissionReceived', 'Redraw']);
		expect(ctx.annotations.calls[0].args[0].Description).toBe('Corregido');
	});
});

it('eliminar un recibido pide confirmación y luego lo da de baja y redibuja', () => {
	const ctx = receivedMount();
	return ctx.host.removeItem(RECEIVED).then(function () {
		expect(ctx.confirmations[0].title).toBe('Eliminar elemento recibido');
		expect(callNames(ctx)).toEqual(['DeleteReceivedItem', 'ForgetReceived', 'Redraw']);
		expect(ctx.annotations.calls[0].args).toEqual([31]);
	});
});

it('descargar en modo recibidos exporta el buzón completo', () => {
	const ctx = receivedMount();
	return ctx.host.download(null).then(function () {
		expect(ctx.annotations.calls).toEqual([{ name: 'ExportReceivedAndSave', args: ['kml'] }]);
	});
});

describe('ActiveAnnotations: reapertura tras cambiar de cartografía');

function withStorage() {
	const store = {};
	globalThis.sessionStorage = {
		getItem(key) { return Object.prototype.hasOwnProperty.call(store, key) ? store[key] : null; },
		setItem(key, value) { store[key] = String(value); },
		removeItem(key) { delete store[key]; }
	};
	return store;
}

it('OpenWorkOfList guarda la lista a reabrir y navega a la cartografía', () => {
	setupWindow();
	const store = withStorage();
	window.location = '';
	const annotations = new ActiveAnnotations({});
	annotations.OpenWorkOfList({ Id: 7 }, 5);
	expect(store[ActiveAnnotations.REOPEN_KEY]).toBe('7');
	expect(window.location).toBe('/map/5');
});

it('Start sin lista pendiente solo carga las listas', () => {
	setupWindow();
	withStorage();
	const annotations = new ActiveAnnotations({});
	const calls = [];
	annotations.LoadLists = function () { calls.push('LoadLists'); return resolved(); };
	annotations.ShowPanel = function () { calls.push('ShowPanel'); return resolved(); };
	return annotations.Start().then(function () {
		expect(calls).toEqual(['LoadLists']);
	});
});

it('Start con lista pendiente abre el panel, activa la lista y limpia la marca', () => {
	setupWindow();
	const store = withStorage();
	store[ActiveAnnotations.REOPEN_KEY] = '7';
	const annotations = new ActiveAnnotations({});
	annotations.Lists = new AnnotationLists([LIST]);
	annotations.ShowPanel = function () { return resolved(); };
	return annotations.Start().then(function () {
		expect(annotations.Lists.Active().Id).toBe(7);
		expect(sessionStorage.getItem(ActiveAnnotations.REOPEN_KEY)).toBeNull();
	});
});
