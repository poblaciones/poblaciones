import { describe, it, expect } from './_harness.mjs';
import { setupWindow } from './fixtures.mjs';
import ActiveAnnotations from '@/map/classes/ActiveAnnotations';
import { axiosDouble } from './_stubs/userSettings.mjs';
import AnnotationLists from '@/map/classes/AnnotationLists';
import AnnotationTypes from '@/map/classes/AnnotationTypes';

describe('ActiveAnnotations: geometría');

it('un punto del visor pasa a Point con longitud primero', () => {
	const geometry = ActiveAnnotations.GeometryToServer('MARKER', [{ lat: -34.5, lng: -58.4 }]);
	expect(geometry).toEqual({ type: 'Point', coordinates: [-58.4, -34.5] });
});

it('el comentario también se guarda como Point', () => {
	const geometry = ActiveAnnotations.GeometryToServer('COMMENT', [{ lat: 1, lng: 2 }]);
	expect(geometry.type).toBe('Point');
});

it('una línea conserva el orden de los puntos', () => {
	const geometry = ActiveAnnotations.GeometryToServer('LINE', [{ lat: 1, lng: 2 }, { lat: 3, lng: 4 }]);
	expect(geometry).toEqual({ type: 'LineString', coordinates: [[2, 1], [4, 3]] });
});

it('un polígono se envía con el anillo cerrado', () => {
	const geometry = ActiveAnnotations.GeometryToServer('POLYGON', [{ lat: 0, lng: 0 }, { lat: 0, lng: 1 }, { lat: 1, lng: 1 }]);
	expect(geometry.coordinates[0]).toHaveLength(4);
	expect(geometry.coordinates[0][3]).toEqual([0, 0]);
});

it('un tipo desconocido es un error', () => {
	let message = '';
	try {
		ActiveAnnotations.GeometryToServer('CIRCLE', [{ lat: 0, lng: 0 }]);
	} catch (e) {
		message = e.message;
	}
	expect(message).toBe('Tipo de elemento desconocido: CIRCLE');
});

it('un polígono recibido vuelve a anillo abierto con lat y lng', () => {
	const points = ActiveAnnotations.GeometryFromServer({
		type: 'Polygon', coordinates: [[[0, 0], [1, 0], [1, 1], [0, 0]]]
	});
	expect(points).toEqual([{ lat: 0, lng: 0 }, { lat: 0, lng: 1 }, { lat: 1, lng: 1 }]);
});

it('ida y vuelta de una línea', () => {
	const original = [{ lat: -34.1, lng: -58.2 }, { lat: -34.3, lng: -58.9 }];
	const back = ActiveAnnotations.GeometryFromServer(ActiveAnnotations.GeometryToServer('LINE', original));
	expect(back).toEqual(original);
});

it('el envolvente de un punto tiene Min igual a Max', () => {
	const envelope = ActiveAnnotations.Envelope([{ lat: 5, lng: 6 }]);
	expect(envelope.Min).toEqual(envelope.Max);
});

it('el envolvente abarca todos los puntos', () => {
	const envelope = ActiveAnnotations.Envelope([{ lat: 1, lng: 5 }, { lat: -2, lng: 7 }, { lat: 4, lng: 3 }]);
	expect(envelope).toEqual({ Min: { Lat: -2, Lon: 3 }, Max: { Lat: 4, Lon: 7 } });
});

describe('ActiveAnnotations: elementos y listas');

it('el color se guarda sin numeral y se recupera con numeral', () => {
	expect(ActiveAnnotations.ColorToServer('#2196F3')).toBe('2196F3');
	expect(ActiveAnnotations.ColorFromServer('2196f3')).toBe('#2196f3');
});

it('sin color se mantiene nulo en ambos sentidos', () => {
	expect(ActiveAnnotations.ColorToServer(undefined)).toBeNull();
	expect(ActiveAnnotations.ColorFromServer(null)).toBeNull();
});

it('el elemento enviado usa título como Caption y comentario como Description', () => {
	const sent = ActiveAnnotations.ItemToServer({
		Type: 'MARKER', Description: 'Escuela', DescriptionLong: 'Sin techo', Color: '#FF0000', Geometry: [{ lat: 1, lng: 2 }]
	});
	expect(sent.Caption).toBe('Escuela');
	expect(sent.Description).toBe('Sin techo');
	expect(sent.Color).toBe('FF0000');
});

it('el elemento recibido trae lista, título, comentario y envolvente', () => {
	const item = ActiveAnnotations.ItemFromServer({
		Id: 7, ListId: 3, Type: 'LINE', Caption: 'Ruta', Description: 'Cortada', Color: null,
		Geometry: { type: 'LineString', coordinates: [[2, 1], [4, 3]] }, AuthorName: 'Ana', LengthMeters: 100, AreaSquareMeters: null
	});
	expect(item.Id).toBe(7);
	expect(item.AnnotationId).toBe(3);
	expect(item.Description).toBe('Ruta');
	expect(item.DescriptionLong).toBe('Cortada');
	expect(item.Color).toBeNull();
	expect(item.Envelope.Max).toEqual({ Lat: 3, Lon: 4 });
});

it('la lista enviada lleva solo lo que el servidor valida', () => {
	const sent = ActiveAnnotations.ListToServer({ Id: 1, Name: 'A', Type: 'MARKER', Color: '#E91E63', WorkId: 10, Permissions: [], Role: 'owner' });
	expect(sent).toEqual({ Name: 'A', Type: 'MARKER', Color: '#E91E63', WorkId: 10, Permissions: [] });
});

it('una lista de comentarios se envía con su color', () => {
	const sent = ActiveAnnotations.ListToServer({ Name: 'A', Type: 'COMMENT', Color: '#E53935', WorkId: null, Permissions: [] });
	expect(sent.Color).toBe('#E53935');
});

it('la lista recibida omite Permissions y Owner cuando el servidor no los envía', () => {
	const list = ActiveAnnotations.ListFromServer({ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: '#E91E63', WorkId: null });
	expect(list.Permissions === undefined).toBeTruthy();
	expect(list.Owner === undefined).toBeTruthy();
});

it('la lista recibida trae su color, el nombre de su cartografía base y la propietaria', () => {
	const owner = { Identifier: 'ana@ejemplo.org', Name: 'Ana' };
	const list = ActiveAnnotations.ListFromServer({ Id: 1, Name: 'A', Role: 'owner', Type: 'LINE', Color: '#4CAF50', WorkId: 7, WorkName: 'Escuelas', Owner: owner });
	expect(list.Color).toBe('#4CAF50');
	expect(ActiveAnnotations.ListFromServer({ Id: 2, Type: 'LINE', Color: '#e53935' }).Color).toBe('#E53935');
	expect(list.WorkName).toBe('Escuelas');
	expect(list.Owner).toEqual(owner);
});

it('las listas de comentarios sin color se ven amarillas; las demás sin color reciben uno por id', () => {
	expect(ActiveAnnotations.ListFromServer({ Id: 1, Type: 'COMMENT', Color: '#4caf50' }).Color).toBe('#4CAF50');
	expect(ActiveAnnotations.ListFromServer({ Id: 1, Type: 'COMMENT', Color: null }).Color).toBe(AnnotationTypes.COMMENT_COLOR);
	expect(ActiveAnnotations.ListFromServer({ Id: 3, Type: 'MARKER', Color: null }).Color).toBe(ActiveAnnotations.ColorForList(3));
});

describe('ActiveAnnotations: servidor');

function installFakeSegMap(responseData) {
	const calls = [];
	global.window = global.window || {};
	window.host = 'http://srv';
	window.SegMap = {
		Get(url, params) {
			calls.push({ verb: 'GET', url: url, params: params });
			return Promise.resolve({ data: responseData });
		},
		Post(url, args) {
			calls.push({ verb: 'POST', url: url, args: args });
			return Promise.resolve({ data: responseData });
		}
	};
	return calls;
}

it('crear elemento envía la lista y los datos adaptados y devuelve el elemento del cliente', async () => {
	const calls = installFakeSegMap({ Id: 9, ListId: 4, Type: 'MARKER', Caption: 'X', Description: '', Color: null,
		Geometry: { type: 'Point', coordinates: [2, 1] } });
	const saved = await new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).CreateItem(4, { Type: 'MARKER', Description: 'X', DescriptionLong: '', Color: null, Geometry: [{ lat: 1, lng: 2 }] });
	expect(calls[0].url).toBe('http://srv/services/annotations/CreateItem');
	expect(calls[0].args.l).toBe(4);
	expect(calls[0].args.d.Caption).toBe('X');
	expect(saved.Id).toBe(9);
	expect(saved.Geometry).toEqual([{ lat: 1, lng: 2 }]);
});

const COMMENT_FROM_SERVER = {
	Id: 20, ListId: 4, Type: 'COMMENT', Caption: 'Revisar', Description: '', Color: null,
	Geometry: { type: 'Point', coordinates: [2, 1] }, Created: '2026-06-09 10:05:00', Updated: '2026-06-10 08:30:00',
	AuthorName: 'Ana', AuthorEmail: 'ana@x.org',
	Blocks: [
		{ Id: 1, Text: 'Primero', AuthorName: 'Ana', AuthorEmail: 'ana@x.org', Created: '2026-06-09 10:05:00', Updated: '2026-06-09 10:05:00', Mine: true },
		{ Id: 2, Text: 'Segundo', AuthorName: null, AuthorEmail: null, Created: '2026-06-10 08:30:00', Updated: '2026-06-10 08:30:00', Mine: false }
	]
};

it('un comentario trae sus bloques con fecha y hora, y su texto es el del primer bloque', () => {
	const element = ActiveAnnotations.ItemFromServer(COMMENT_FROM_SERVER);
	expect(element.CreatedAt).toBe('2026-06-09 10:05:00');
	expect(element.UpdatedAt).toBe('2026-06-10 08:30:00');
	expect(element.DescriptionLong).toBe('Primero');
	expect(element.Blocks).toHaveLength(2);
	expect(element.Blocks[0].Mine).toBe(true);
	expect(element.Blocks[1].Author).toBe(ActiveAnnotations.DELETED_ACCOUNT);
	expect(element.Blocks[0].Edited).toBe(false);
	expect(element.Blocks[0].When).toBe('el 09/06/2026');
});

it('un elemento sin bloques no los define', () => {
	const element = ActiveAnnotations.ItemFromServer({ Id: 1, ListId: 1, Type: 'MARKER', Caption: 'X', Description: 'd', Color: null,
		Geometry: { type: 'Point', coordinates: [2, 1] } });
	expect(element.Blocks === undefined).toBeTruthy();
	expect(element.DescriptionLong).toBe('d');
});

it('responder envía el comentario y el texto, y deja el comentario actualizado en el panel', async () => {
	const calls = installFakeSegMap(COMMENT_FROM_SERVER);
	const annotations = new ActiveAnnotations({ User: { Logged: true, Settings: {} } });
	const updated = await annotations.AddBlock(20, 'Segundo');
	expect(calls[0].url).toBe('http://srv/services/annotations/AddItemBlock');
	expect(calls[0].args).toEqual({ i: 20, t: 'Segundo' });
	expect(updated.Blocks).toHaveLength(2);
	expect(annotations.State.Items[0].Blocks).toHaveLength(2);
});

it('editar y eliminar un bloque envían el id del bloque', async () => {
	const calls = installFakeSegMap(COMMENT_FROM_SERVER);
	const annotations = new ActiveAnnotations({ User: { Logged: true, Settings: {} } });
	await annotations.UpdateBlock(2, 'Corregido');
	await annotations.DeleteBlock(2);
	expect(calls[0].url).toBe('http://srv/services/annotations/UpdateItemBlock');
	expect(calls[0].args).toEqual({ b: 2, t: 'Corregido' });
	expect(calls[1].url).toBe('http://srv/services/annotations/DeleteItemBlock');
	expect(calls[1].args).toEqual({ b: 2 });
});

const REMEMBER_LISTS = [
	{ Id: 4, Name: 'A', Color: null, Role: 'owner', Type: 'MARKER' },
	{ Id: 5, Name: 'B', Color: null, Role: 'owner', Type: 'MARKER' }
];

it('elegir una lista la guarda en las preferencias del usuario', async () => {
	installFakeSegMap(REMEMBER_LISTS);
	axiosDouble.reset();
	const config = { User: { Logged: true, Settings: {} } };
	const annotations = new ActiveAnnotations(config);
	await annotations.LoadLists();
	annotations.Lists.Activate(5);
	expect(config.User.Settings.annotations_last_list).toBe(5);
	expect(axiosDouble.posts[0].url).toBe('http://srv/services/user/SetSetting');
	expect(axiosDouble.posts[0].args).toEqual({ k: 'annotations_last_list', v: '5' });
});

it('al cargar las listas se abre en la última elegida en una sesión anterior', async () => {
	installFakeSegMap(REMEMBER_LISTS);
	axiosDouble.reset();
	const annotations = new ActiveAnnotations({ User: { Logged: true, Settings: { annotations_last_list: 5 } } });
	await annotations.LoadLists();
	expect(annotations.Lists.Active().Id).toBe(5);
	expect(axiosDouble.posts).toHaveLength(0);
});

it('cargar listas reemplaza las del modelo con las del servidor', async () => {
	installFakeSegMap([{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: null, WorkId: null, OwnerName: 'Ana', ItemCount: 2 }]);
	const annotations = new ActiveAnnotations({ User: { Logged: true, Settings: {} } });
	await annotations.LoadLists();
	expect(annotations.Lists.lists).toHaveLength(1);
	expect(annotations.Lists.Find(1).ItemCount).toBe(2);
});

it('eliminar elemento envía su id', async () => {
	const calls = installFakeSegMap('OK');
	await new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).DeleteItem(12);
	expect(calls[0].url).toBe('http://srv/services/annotations/DeleteItem');
	expect(calls[0].args.i).toBe(12);
});

it('el comentario al buzón envía cartografía, datos adaptados, contacto y anonimato', async () => {
	const calls = installFakeSegMap({ Id: 1 });
	await new ActiveAnnotations({ User: { Logged: false } }).SendComment(1200, {
		Type: 'MARKER', Title: 'Clausurado', Description: 'Desde marzo', Geometry: [{ lat: 1, lng: 2 }],
		Contact: { Name: 'Pedro', Email: '' }, Anonymous: true
	});
	expect(calls[0].url).toBe('http://srv/services/annotations/SendComment');
	expect(calls[0].args.w).toBe(1200);
	expect(calls[0].args.d.Caption).toBe('Clausurado');
	expect(calls[0].args.d.Geometry).toEqual({ type: 'Point', coordinates: [2, 1] });
	expect(calls[0].args.c).toEqual({ Name: 'Pedro', Email: '' });
	expect(calls[0].args.a).toBe(true);
});

it('resolver la verificación envía solo la respuesta', async () => {
	const calls = installFakeSegMap({ Solved: true });
	await new ActiveAnnotations({ User: { Logged: false } }).SolveCommentCaptcha('7');
	expect(calls[0].url).toBe('http://srv/services/annotations/SolveCommentCaptcha');
	expect(calls[0].args).toEqual({ a: '7' });
});

it('el destino buzón se reconoce por el estado de la barra', () => {
	installFakeSegMap({});
	window.SegMap.toolbarStates = { annotationDestination: 'RECEPTION' };
	const annotations = new ActiveAnnotations({ User: { Logged: false } });
	expect(annotations.IsReceptionDestination()).toBe(true);
	window.SegMap.toolbarStates.annotationDestination = 'LIST';
	expect(annotations.IsReceptionDestination()).toBe(false);
});

it('importar con vista previa envía formato, contenido y la marca de solo validar', async () => {
	const calls = installFakeSegMap({ Total: 1, Valid: 1 });
	await new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).ImportItems(7, 'csv', 'titulo,lat,lon', true);
	expect(calls[0].url).toBe('http://srv/services/annotations/ImportItems');
	expect(calls[0].args).toEqual({ l: 7, f: 'csv', t: 'titulo,lat,lon', p: true });
});

it('exportar pide la lista y el formato y devuelve el archivo', async () => {
	const calls = installFakeSegMap({ FileName: 'a.csv', MimeType: 'text/csv', Content: 'x' });
	const file = await new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).ExportItems(7, 'csv');
	expect(calls[0].params).toEqual({ params: { l: 7, f: 'csv' } });
	expect(file.FileName).toBe('a.csv');
});

it('el popup de importación recibe la lista y callbacks que usan el servidor', async () => {
	const calls = installFakeSegMap({ Total: 1, Valid: 1 });
	let received = null;
	window.Popups = { ImportItems: { show(options) { received = options; return Promise.resolve(0); } } };
	await new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).ShowImport({ Id: 7, Name: 'Relevamiento', Role: 'owner', Type: 'LINE' });
	expect(received.List).toEqual({ Id: 7, Name: 'Relevamiento', Type: 'LINE' });
	await received.preview('kml', '<kml/>');
	await received.import('kml', '<kml/>');
	expect(calls[0].args.p).toBe(true);
	expect(calls[1].args.p).toBe(false);
});

describe('ActiveAnnotations: estado y dibujo en el mapa');

function drawnWith(lists) {
	setupWindow();
	const drawn = { added: [], cleared: 0 };
	window.SegMap.MapsApi = {
		Annotations: {
			addElement(element) { drawn.added.push(element); },
			clearElements() { drawn.cleared++; }
		}
	};
	const annotations = new ActiveAnnotations({});
	annotations.Lists = new AnnotationLists(lists);
	annotations.State.Lists = annotations.Lists;
	return { annotations: annotations, drawn: drawn };
}

function element(id, listId, color) {
	return {
		Id: id, AnnotationId: listId, Type: 'MARKER', Description: 'Título ' + id, DescriptionLong: 'Texto ' + id,
		Color: color, Date: '24/11/2026', Envelope: { Min: { Lat: 1, Lon: 2 }, Max: { Lat: 1, Lon: 2 } }
	};
}

const LISTS = [
	{ Id: 1, Name: 'Primera', Role: 'owner', Type: 'MARKER', Color: '#111111' },
	{ Id: 2, Name: 'Segunda', Role: 'owner', Type: 'MARKER', Color: '#222222' }
];

it('el color de cada lista es estable y cae dentro de la paleta', () => {
	expect(ActiveAnnotations.ColorForList(3)).toBe(ActiveAnnotations.ColorForList(3));
	expect(ActiveAnnotations.ColorForList(0)).toBe(AnnotationTypes.LIST_COLORS[0]);
	expect(ActiveAnnotations.ColorForList(AnnotationTypes.LIST_COLORS.length)).toBe(AnnotationTypes.LIST_COLORS[0]);
});

it('la fecha del servidor se muestra día, mes y año; sin fecha queda vacía', () => {
	expect(ActiveAnnotations.DateText('2026-11-24 10:30:00')).toBe('24/11/2026');
	expect(ActiveAnnotations.DateText(null)).toBe('');
});

it('el elemento del panel toma el título como nombre y el comentario como descripción', () => {
	const item = ActiveAnnotations.PanelItem(element(5, 1, null));
	expect(item.Name).toBe('Título 5');
	expect(item.Description).toBe('Texto 5');
	expect(item.ListId).toBe(1);
});

it('el elemento del panel trae su autor y el correo para mostrarlo al pasar el mouse; sin cuenta, «Cuenta eliminada»', () => {
	const author = Object.assign(element(5, 1, null), { AuthorName: 'Ana Pérez', AuthorEmail: 'ana@example.org' });
	const item = ActiveAnnotations.PanelItem(author);
	expect(item.Author).toBe('Ana Pérez');
	expect(item.AuthorEmail).toBe('ana@example.org');
	expect(ActiveAnnotations.PanelItem(element(6, 1, null)).Author).toBe('Cuenta eliminada');
});

it('el elemento que llega del servidor conserva el correo del autor', () => {
	const item = ActiveAnnotations.ItemFromServer({
		Id: 7, ListId: 3, Type: 'LINE', Caption: 'Ruta', Description: '', Color: null,
		Geometry: { type: 'LineString', coordinates: [[2, 1], [4, 3]] }, AuthorName: 'Ana', AuthorEmail: 'ana@example.org'
	});
	expect(item.AuthorEmail).toBe('ana@example.org');
});

it('recordar un elemento lo suma al panel y recordarlo de nuevo lo reemplaza sin duplicar', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	const edited = element(5, 1, null);
	edited.Description = 'Cambiado';
	ctx.annotations.Repermission(edited);
	expect(ctx.annotations.State.Items).toHaveLength(1);
	expect(ctx.annotations.State.Items[0].Name).toBe('Cambiado');
	expect(ctx.annotations.FindElement(5).Description).toBe('Cambiado');
});

it('olvidar un elemento lo quita del panel y del almacén', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.Forget(5);
	expect(ctx.annotations.State.Items).toHaveLength(0);
	expect(ctx.annotations.FindElement(5) === undefined).toBe(true);
});

it('olvidar una lista quita sus elementos y su marca de oculta', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.Repermission(element(6, 2, null));
	ctx.annotations.State.HiddenListIds = [1];
	ctx.annotations.ForgetList(1);
	expect(ctx.annotations.State.Items.map(function (item) { return item.Id; })).toEqual([6]);
	expect(ctx.annotations.State.HiddenListIds).toEqual([]);
});

it('con las anotaciones ocultas, redibujar limpia el mapa y no dibuja nada', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.State.Visible = false;
	ctx.annotations.Redraw();
	expect(ctx.drawn.cleared).toBe(1);
	expect(ctx.drawn.added).toHaveLength(0);
});

it('visibles, se dibujan solo los elementos de listas no ocultas, con el color de la lista si el elemento no tiene uno', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.Repermission(element(6, 2, '#abcdef'));
	ctx.annotations.State.HiddenListIds = [2];
	ctx.annotations.SetVisible(true);
	expect(ctx.drawn.added.map(function (e) { return e.Id; })).toEqual([5]);
	expect(ctx.drawn.added[0].Color).toBe('#111111');
});

it('los elementos se dibujan con el color de su lista, aunque tengan uno propio', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(6, 2, '#abcdef'));
	ctx.annotations.SetVisible(true);
	expect(ctx.drawn.added[0].Color).toBe('#222222');
});

it('alternar la visibilidad de una lista la oculta y luego la vuelve a mostrar', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.SetVisible(true);
	ctx.annotations.ToggleListVisibility(LISTS[0]);
	expect(ctx.annotations.IsListHidden(1)).toBe(true);
	ctx.annotations.ToggleListVisibility(LISTS[0]);
	expect(ctx.annotations.IsListHidden(1)).toBe(false);
	expect(ctx.drawn.added.map(function (e) { return e.Id; })).toEqual([5, 5]);
});

it('quitar una lista del cliente la saca del modelo, de los elementos y del mapa', () => {
	const ctx = drawnWith(LISTS);
	ctx.annotations.Repermission(element(5, 1, null));
	ctx.annotations.SetVisible(true);
	ctx.annotations.DropList(1);
	expect(ctx.annotations.Lists.Find(1)).toBeNull();
	expect(ctx.annotations.State.Items).toHaveLength(0);
	expect(ctx.drawn.added).toHaveLength(1);
});

const USER = { User: 'pablo@ejemplo.org', Firstname: 'Pablo', Lastname: 'De Grande', Logged: true };

it('las opciones de «Configurar» informan la cartografía abierta, que es la única que se puede fijar', () => {
	setupWindow();
	window.SegMap.Work = { Current: { Id: 4, Metadata: { Name: 'Escuelas' } } };
	const list = { Id: 1, Name: 'A', Type: 'MARKER' };
	const options = new ActiveAnnotations({ User: USER }).ListConfigOptions(list, { ItemCount: 3 });
	expect(options.list).toBe(list);
	expect(options.currentWork).toEqual({ Id: 4, Name: 'Escuelas' });
	expect(options.settings).toEqual({ ItemCount: 3 });
});

it('sin cartografía abierta no se ofrece ninguna', () => {
	setupWindow();
	window.SegMap.Work = { Current: null };
	const options = new ActiveAnnotations({ User: USER }).ListConfigOptions({ Id: 1 }, {});
	expect(options.currentWork).toBeNull();
});

it('una lista nueva propone el próximo color libre y a la cuenta actual como propietaria', () => {
	setupWindow();
	window.SegMap.Work = { Current: null };
	const annotations = new ActiveAnnotations({ User: USER });
	annotations.Lists = new AnnotationLists([{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: '#E53935' }]);
	const options = annotations.ListConfigOptions(null, { Type: 'LINE' });
	expect(options.settings.Type).toBe('LINE');
	expect(options.settings.Color).toBe('#2196F3');
	expect(options.settings.Owner).toEqual({ Identifier: 'pablo@ejemplo.org', Name: 'Pablo De Grande' });
});

it('crear una lista desde el alta de un elemento fija su tipo', async () => {
	setupWindow();
	window.SegMap.Work = { Current: null };
	let shown = null;
	window.Popups = { ListConfig: { show(options) { shown = options; return Promise.resolve(null); } } };
	await new ActiveAnnotations({ User: USER }).RequestNewList('POLYGON');
	expect(shown.settings.LockedType).toBe('POLYGON');
});

it('mostrar el panel carga listas y elementos, hace visibles las anotaciones y abre el panel izquierdo', async () => {
	const ctx = drawnWith(LISTS);
	const opened = [];
	window.Panels = { Left: { Add(panel) { opened.push(panel); } } };
	ctx.annotations.LoadLists = function () { return Promise.resolve(); };
	ctx.annotations.LoadItems = function (listId) { return Promise.resolve([element(listId * 10, listId, null)]); };
	await ctx.annotations.ShowPanel();
	expect(ctx.annotations.State.Visible).toBe(true);
	expect(ctx.annotations.State.Items).toHaveLength(2);
	expect(opened).toHaveLength(1);
	expect(opened[0].Key.Id).toBe('annotations');
});

it('quien no tiene listas propias recibe una por tipo, en orden, al abrir el panel', async () => {
	const ctx = drawnWith([]);
	window.Panels = { Left: { Add() {} } };
	const created = [];
	ctx.annotations.LoadLists = function () { return Promise.resolve(); };
	ctx.annotations.LoadItems = function () { return Promise.resolve([]); };
	ctx.annotations.CreateList = function (list) {
		created.push(list.Name);
		return Promise.resolve(Object.assign({ Id: created.length, Role: 'owner' }, list));
	};
	await ctx.annotations.ShowPanel();
	expect(created).toEqual(['Mis comentarios', 'Mis marcadores', 'Mis líneas', 'Mis zonas', 'Mis vistas']);
	expect(ctx.annotations.Lists.Mine()).toHaveLength(5);
});

it('antes de un alta, si no hay lista editable del tipo, se crea la lista por defecto', async () => {
	const ctx = drawnWith(LISTS);
	const created = [];
	ctx.annotations.CreateList = function (list) {
		created.push(list);
		return Promise.resolve(Object.assign({ Id: 9, Role: 'owner' }, list));
	};
	await ctx.annotations.EnsureListForType('MARKER');
	expect(created).toHaveLength(0);
	await ctx.annotations.EnsureListForType('POLYGON');
	expect(created.map(function (l) { return l.Name; })).toEqual(['Mis zonas']);
	expect(ctx.annotations.Lists.ListForNewItem('POLYGON').Id).toBe(9);
});

it('el clic sobre un elemento del mapa activa su lista, lo selecciona y pide su ficha al panel', () => {
	const ctx = drawnWith(LISTS);
	const opened = [];
	const selected = [];
	window.Panels = { Left: { Add(panel) { opened.push(panel); } } };
	ctx.annotations.Repermission(element(6, 2, null));
	window.SegMap.MapsApi.Annotations.clearSelection = function () { selected.push('clear'); };
	window.SegMap.MapsApi.Annotations.selectElement = function (id) { selected.push(id); };
	ctx.annotations.ShowElement(6);
	expect(ctx.annotations.Lists.Active().Id).toBe(2);
	expect(ctx.annotations.State.Focus).toEqual({ Id: 6, Seq: 1 });
	expect(selected).toEqual(['clear', 6]);
	expect(opened).toHaveLength(1);
});

it('cerrar el panel oculta las anotaciones', () => {
	const ctx = drawnWith(LISTS);
	const closed = [];
	window.Panels = { Left: { doClose(e, id) { closed.push(id); } } };
	ctx.annotations.State.Visible = true;
	ctx.annotations.HidePanel();
	expect(ctx.annotations.State.Visible).toBe(false);
	expect(closed).toEqual(['annotations']);
});

describe('ActiveAnnotations: recibidos del buzón');

const RECEIVED_ROW = {
	Id: 31, WorkId: 5, Type: 'COMMENT', Caption: 'Falta una calle', Description: 'No figura', Color: null,
	Geometry: { type: 'Point', coordinates: [-58.4, -34.6] }, Status: 'N', Created: '2026-11-20 09:00:00',
	AuthorName: 'Ana Pérez', AuthorEmail: 'ana@example.org'
};

function receivedApi(data) {
	const calls = installFakeSegMap(data);
	window.SegMap.Work = { Current: { Id: 705 } };
	return calls;
}

it('el estado del servidor se traduce a los nombres del panel y viceversa', () => {
	expect(ActiveAnnotations.ReceivedStatusFromServer('N')).toBe('new');
	expect(ActiveAnnotations.ReceivedStatusFromServer('V')).toBe('seen');
	expect(ActiveAnnotations.ReceivedStatusFromServer('R')).toBe('done');
	expect(ActiveAnnotations.ReceivedStatusToServer('done')).toBe('R');
});

it('un estado desconocido es un error', () => {
	let message = '';
	try {
		ActiveAnnotations.ReceivedStatusToServer('archivado');
	} catch (e) {
		message = e.message;
	}
	expect(message).toBe('Estado de elemento recibido desconocido: archivado');
});

it('el recibido del cliente trae estado, autor y correo de contacto', () => {
	const element = ActiveAnnotations.ReceivedFromServer(RECEIVED_ROW);
	expect(element.Status).toBe('new');
	expect(element.AuthorName).toBe('Ana Pérez');
	expect(element.AuthorEmail).toBe('ana@example.org');
	expect(element.Description).toBe('Falta una calle');
	expect(element.Date).toBe('20/11/2026');
});

it('en el panel, un recibido sin autor figura como anónimo y no tiene lista', () => {
	const element = ActiveAnnotations.ReceivedFromServer(Object.assign({}, RECEIVED_ROW, { AuthorName: null }));
	const item = ActiveAnnotations.ReceivedPanelItem(element);
	expect(item.Author).toBe('Anónimo');
	expect(item.Status).toBe('new');
	expect(item.ListId === undefined).toBe(true);
});

it('cargar recibidos pide los de la cartografía abierta con su id publicado', async () => {
	const calls = receivedApi({ Items: [RECEIVED_ROW], Counts: { N: 1, V: 0, R: 0 } });
	const items = await new ActiveAnnotations({}).LoadReceived();
	expect(calls[0].url).toBe('http://srv/services/annotations/GetReceivedItems');
	expect(calls[0].params).toEqual({ params: { w: 705 } });
	expect(items).toHaveLength(1);
	expect(items[0].Status).toBe('new');
});

it('cambiar el estado envía el código del servidor', async () => {
	const calls = receivedApi(Object.assign({}, RECEIVED_ROW, { Status: 'R' }));
	const updated = await new ActiveAnnotations({}).SetReceivedStatus(31, 'done');
	expect(calls[0].url).toBe('http://srv/services/annotations/SetReceivedStatus');
	expect(calls[0].args).toEqual({ w: 705, i: 31, s: 'R' });
	expect(updated.Status).toBe('done');
});

it('editar un recibido envía título, comentario y geometría', async () => {
	const calls = receivedApi(RECEIVED_ROW);
	const element = ActiveAnnotations.ReceivedFromServer(RECEIVED_ROW);
	element.Description = 'Corregido';
	await new ActiveAnnotations({}).UpdateReceivedItem(element);
	expect(calls[0].url).toBe('http://srv/services/annotations/UpdateReceivedItem');
	expect(calls[0].args.i).toBe(31);
	expect(calls[0].args.w).toBe(705);
	expect(calls[0].args.d.Caption).toBe('Corregido');
});

it('eliminar un recibido envía cartografía e id', async () => {
	const calls = receivedApi({});
	await new ActiveAnnotations({}).DeleteReceivedItem(31);
	expect(calls[0].url).toBe('http://srv/services/annotations/DeleteReceivedItem');
	expect(calls[0].args).toEqual({ w: 705, i: 31 });
});

it('recordar un recibido lo suma al panel y recordarlo de nuevo lo reemplaza', () => {
	setupWindow();
	const annotations = new ActiveAnnotations({});
	const element = ActiveAnnotations.ReceivedFromServer(RECEIVED_ROW);
	annotations.RepermissionReceived(element);
	element.Status = 'seen';
	annotations.RepermissionReceived(element);
	expect(annotations.State.Received).toHaveLength(1);
	expect(annotations.State.Received[0].Status).toBe('seen');
	annotations.ForgetReceived(31);
	expect(annotations.State.Received).toHaveLength(0);
});

it('mostrar el buzón pasa al modo recibidos, dibuja los comentarios en amarillo y abre el panel', async () => {
	const ctx = drawnWith(LISTS);
	const opened = [];
	window.Panels = { Left: { Add(panel) { opened.push(panel); } } };
	ctx.annotations.LoadReceived = function () { return Promise.resolve([ActiveAnnotations.ReceivedFromServer(RECEIVED_ROW)]); };
	ctx.annotations.Repermission(element(5, 1, null));
	await ctx.annotations.ShowReceived();
	expect(ctx.annotations.State.Mode).toBe('received');
	expect(ctx.annotations.State.Received).toHaveLength(1);
	expect(ctx.drawn.added.map(function (e) { return e.Id; })).toEqual([31]);
	expect(ctx.drawn.added[0].Color).toBe(AnnotationTypes.COMMENT_COLOR);
	expect(opened).toHaveLength(1);
});

it('lo recibido que no es comentario se dibuja con el color de recibidos', async () => {
	const ctx = drawnWith(LISTS);
	window.Panels = { Left: { Add() {} } };
	const marker = Object.assign({}, RECEIVED_ROW, { Type: 'MARKER' });
	ctx.annotations.LoadReceived = function () { return Promise.resolve([ActiveAnnotations.ReceivedFromServer(marker)]); };
	await ctx.annotations.ShowReceived();
	expect(ctx.drawn.added[0].Color).toBe(ActiveAnnotations.RECEIVED_COLOR);
});

it('volver a las anotaciones restablece el modo y dibuja las listas', async () => {
	const ctx = drawnWith(LISTS);
	window.Panels = { Left: { Add() {} } };
	ctx.annotations.State.Mode = 'received';
	ctx.annotations.LoadLists = function () { return Promise.resolve(); };
	ctx.annotations.LoadItems = function () { return Promise.resolve([element(5, 1, null)]); };
	await ctx.annotations.ShowPanel();
	expect(ctx.annotations.State.Mode).toBe('annotations');
	expect(ctx.drawn.added.map(function (e) { return e.Id; })).toEqual([5]);
});

it('descargar los recibidos pide el formato y guarda el archivo', async () => {
	const saved = [];
	const original = ActiveAnnotations.SaveFile;
	ActiveAnnotations.SaveFile = function (file) { saved.push(file); };
	const calls = receivedApi({ FileName: 'recibidos.kml', MimeType: 'application/vnd.google-earth.kml+xml', Content: '<kml/>' });
	await new ActiveAnnotations({}).ExportReceivedAndSave('kml');
	ActiveAnnotations.SaveFile = original;
	expect(calls[0].url).toBe('http://srv/services/annotations/ExportReceivedItems');
	expect(calls[0].params).toEqual({ params: { w: 705, f: 'kml' } });
	expect(saved).toHaveLength(1);
});

describe('ActiveAnnotations: vistas');

it('RestoreView deshabilita la ruta antes de restituir, para que nada reescriba la dirección al recargar', () => {
	const events = [];
	const saveRoute = { Disabled: false };
	global.window = {
		SegMap: { SaveRoute: saveRoute },
		location: { origin: 'https://mapa.example', reload() { events.push('reload disabled=' + saveRoute.Disabled); } },
		history: { pushState(state, title, url) { events.push('push ' + url + ' disabled=' + saveRoute.Disabled); } }
	};
	new ActiveAnnotations({ User: { Logged: true, Settings: {} } }).RestoreView({ Id: 3, Url: '/map/12/#/@1,2,3z/l=8601!v3' });
	expect(saveRoute.Disabled).toBe(true);
	expect(events).toEqual(['push /map/12/#/@1,2,3z/l=8601!v3 disabled=true', 'reload disabled=true']);
});
