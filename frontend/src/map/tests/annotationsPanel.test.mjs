import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import AnnotationsPanel from '@/map/components/widgets/annotations/annotationsPanel.vue';
import AnnotationLists from '@/map/classes/AnnotationLists';

function point(lat, lon) {
	return { Min: { Lat: lat, Lon: lon }, Max: { Lat: lat, Lon: lon } };
}

function makeLists() {
	return new AnnotationLists([
		{ Id: 1, Name: 'Relevamiento', Color: '#b45309', Role: 'owner', Type: 'MARKER' },
		{ Id: 2, Name: 'Observaciones', Color: '#17607a', Role: 'owner', Type: 'LINE' },
		{ Id: 4, Name: 'Revisión CUE', Color: '#F5B800', Role: 'edit', OwnerName: 'Marta Gil', Type: 'COMMENT' },
		{ Id: 5, Name: 'Encuesta', Color: '#be185d', Role: 'view', OwnerName: 'Lucía Pérez', Type: 'MARKER' }
	]);
}

function makeItems() {
	return [
		{ Id: 1, ListId: 1, Name: 'Escuela sin rampa', Type: 'MARKER', Date: '14 may', Description: 'd', Envelope: point(-34.5, -60.5) },
		{ Id: 2, ListId: 1, Name: 'Entrada lateral', Type: 'MARKER', Date: '14 may', Description: 'd', Envelope: point(-34.2, -60.2) },
		{ Id: 3, ListId: 1, Name: 'Escuela rural', Type: 'MARKER', Date: '18 may', Description: 'd', Envelope: point(-31, -64) },
		{ Id: 5, ListId: 2, Name: 'Recorrido escolar', Type: 'LINE', Date: '2 jun', Description: 'd', Envelope: point(-34.7, -60.7) },
		{ Id: 8, ListId: 4, Name: 'Confirmar con la regional', Type: 'COMMENT', Date: '9 jun', Description: 'd', Envelope: point(-34.6, -60.6) },
		{ Id: 15, ListId: 5, Name: 'Salón comunitario', Type: 'MARKER', Date: '1 jul', Description: 'd', Envelope: point(-34.4, -60.4) }
	];
}

function makeReceived() {
	return [
		{ Id: 11, Name: 'Clausurado', Type: 'MARKER', Date: '21 oct', Description: 'd', Author: 'Lucía Pérez', Status: 'new', Envelope: point(-34.5, -60.6) },
		{ Id: 12, Name: 'Aulas incorrectas', Type: 'COMMENT', Date: '19 oct', Description: 'd', Author: 'Anónimo', Status: 'new', Envelope: point(-34.3, -60.4) },
		{ Id: 13, Name: 'Dirección vieja', Type: 'MARKER', Date: '12 oct', Description: 'd', Author: 'Marta Gil', Status: 'seen', Envelope: point(-34.6, -60.2) },
		{ Id: 14, Name: 'Falta modalidad', Type: 'COMMENT', Date: '2 oct', Description: 'd', Author: 'Pedro Díaz', Status: 'done', Envelope: point(-31, -64) }
	];
}

function mountAnnotations(activeId) {
	setupWindow();
	const lists = makeLists();
	lists.Activate(activeId);
	return mountLite(AnnotationsPanel, { props: { mode: 'annotations', lists: lists, items: makeItems() } });
}

function mountReceived(canManage) {
	setupWindow();
	return mountLite(AnnotationsPanel, { props: { mode: 'received', lists: null, items: makeReceived(), canManageReceived: canManage } });
}

describe('annotationsPanel: modo anotaciones');

it('el título es «Anotaciones», sea la lista propia o compartida', () => {
	expect(mountAnnotations(1).title).toBe('Anotaciones');
	expect(mountAnnotations(4).title).toBe('Anotaciones');
});

it('lista todos los elementos de la lista activa, estén o no en la vista del mapa, y los cuenta', () => {
	const panel = mountAnnotations(1);
	expect(panel.rows.map(function (r) { return r.item.Id; })).toEqual([1, 2, 3]);
	expect(panel.footerText).toBe('3 elementos');
});

it('debajo del título indica el tipo de la lista y, si es compartida, de quién es y con qué permiso', () => {
	expect(mountAnnotations(1).subtitle).toBe('Marcadores');
	expect(mountAnnotations(4).subtitle).toBe('Comentarios · Marta Gil · Puede editar');
});

it('cada fila indica quién creó el elemento y, al pasar el mouse, su correo', () => {
	const panel = mountAnnotations(1);
	panel.items[0].Author = 'Ana Pérez';
	panel.items[0].AuthorEmail = 'ana@example.org';
	expect(panel.rows[0].subtitle).toBe('Ana Pérez');
	expect(panel.rows[0].subtitleTitle).toBe('ana@example.org');
	expect(panel.rows[1].subtitle).toBe('');
});

it('la ficha ofrece editar y eliminar como íconos solo si la lista se puede editar', () => {
	const panel = mountAnnotations(1);
	panel.selectedId = 1;
	expect(panel.canEditSelected).toBe(true);
	const shared = mountAnnotations(5);
	shared.selectedId = 15;
	expect(shared.canEditSelected).toBe(false);
});

it('la ficha informa tiempo y persona en sendos tooltips, sin decir el tipo', () => {
	const panel = mountAnnotations(1);
	panel.items[0].Author = 'Ana Pérez';
	panel.items[0].AuthorEmail = 'ana@example.org';
	panel.items[0].CreatedAt = '2020-05-14 10:30:00';
	panel.items[0].UpdatedAt = '2020-05-15 09:00:00';
	panel.selectedId = 1;
	expect(panel.timeTitle).toBe('Creado el 14/05/2020\nModificado el 15/05/2020');
	expect(panel.userTitle).toBe('Creado por Ana Pérez\nana@example.org');
});

it('si no hubo modificaciones, el tooltip de tiempo informa solo la creación', () => {
	const panel = mountAnnotations(1);
	panel.items[0].CreatedAt = '2020-05-14 10:30:00';
	panel.items[0].UpdatedAt = '2020-05-14 10:30:00';
	panel.selectedId = 1;
	expect(panel.timeTitle).toBe('Creado el 14/05/2020');
});

it('en una lista no se repite el tipo en cada fila; en una búsqueda sí', () => {
	const panel = mountAnnotations(1);
	expect(panel.rows[0].kindLabel).toBe('');
	panel.query = 'Confirmar';
	expect(panel.rows[0].kindLabel).toBe('Comentario');
});

it('los comentarios y los marcadores se muestran con su ícono; los comentarios, en amarillo', () => {
	const panel = mountAnnotations(4);
	expect(panel.rows[0].iconClass).toBe('fas fa-comment');
	expect(panel.rows[0].color).toBe('#F5B800');
	expect(mountAnnotations(1).rows[0].iconClass).toBe('fas fa-map-marker-alt');
});

it('un clic en el mapa abre la ficha del elemento y limpia la búsqueda', () => {
	const panel = mountAnnotations(1);
	panel.query = 'x';
	AnnotationsPanel.watch.focus.handler.call(panel, { Id: 2, Seq: 1 });
	expect(panel.selectedId).toBe(2);
	expect(panel.query).toBe('');
	expect(panel.selected.Name).toBe('Entrada lateral');
});

it('un pedido sin elemento no cambia la ficha', () => {
	const panel = mountAnnotations(1);
	panel.selectedId = 1;
	AnnotationsPanel.watch.focus.handler.call(panel, { Id: null, Seq: 4 });
	expect(panel.selectedId).toBe(1);
});

it('la búsqueda recorre todas las listas y muestra a cuál pertenece cada resultado', () => {
	const panel = mountAnnotations(1);
	panel.query = 'e';
	const names = panel.rows.map(function (r) { return r.subtitle; });
	expect(panel.result.Searching).toBe(true);
	expect(names.indexOf('Observaciones') !== -1).toBe(true);
	expect(names.indexOf('Revisión CUE') !== -1).toBe(true);
});

it('el selector agrupa las listas y cuenta los elementos de cada una', () => {
	const panel = mountAnnotations(1);
	expect(panel.listGroups.map(function (g) { return g.Title; })).toEqual(['Mis listas', 'Compartidas conmigo']);
	expect(panel.listCount(panel.lists.Find(1))).toBe(3);
	expect(panel.listSubtitle(panel.lists.Find(1))).toBe('');
	expect(panel.listSubtitle(panel.lists.Find(4))).toBe('Marta Gil · Puede editar');
});

it('elegir una lista limpia la búsqueda y emite el evento', () => {
	const panel = mountAnnotations(1);
	panel.query = 'x';
	panel.listMenuOpen = true;
	panel.selectList(panel.lists.Find(2));
	expect(panel.query).toBe('');
	expect(panel.listMenuOpen).toBe(false);
	expect(panel.$emitted.map(function (e) { return e.event; })).toEqual(['selectList']);
});

describe('annotationsPanel: menú de opciones');

function keys(panel) {
	return panel.moreItems.filter(function (i) { return !i.separator; }).map(function (i) { return i.key; });
}

it('una lista propia ofrece configurar, descargar, importar y eliminar, sin opción de ocultar', () => {
	expect(keys(mountAnnotations(1))).toEqual(['configure', 'download', 'import', 'delete']);
});

it('una lista compartida con permiso de edición no se configura ni se elimina, y se puede dejar de ver', () => {
	expect(keys(mountAnnotations(4))).toEqual(['download', 'import', 'stopViewing']);
});

it('una lista de solo lectura no permite importar', () => {
	expect(keys(mountAnnotations(5))).toEqual(['download', 'stopViewing']);
});

describe('annotationsPanel: visibilidad de las listas en el mapa');

it('una lista visible se dibuja con la pelotita rellena y una oculta con un círculo vacío', () => {
	const panel = mountAnnotations(1);
	const list = panel.lists.Find(2);
	expect(panel.dotStyle(list).background).toBe('#17607a');
	panel.hiddenListIds = [2];
	expect(panel.dotStyle(list).background).toBe('transparent');
	expect(panel.dotStyle(list).border).toBe('2px solid #17607a');
});

it('el rótulo del control indica la acción contraria al estado actual', () => {
	const panel = mountAnnotations(1);
	const list = panel.lists.Find(2);
	expect(panel.visibilityTitle(list)).toBe('Ocultar en el mapa');
	panel.hiddenListIds = [2];
	expect(panel.visibilityTitle(list)).toBe('Mostrar en el mapa');
});

it('tocar la pelotita emite el cambio de visibilidad de esa lista, sin activarla', () => {
	const panel = mountAnnotations(1);
	panel.toggleVisibility(panel.lists.Find(2));
	expect(panel.$emitted.map(function (e) { return e.event; })).toEqual(['toggleVisibility']);
	expect(panel.$emitted[0].args[0].Id).toBe(2);
	expect(panel.lists.Active().Id).toBe(1);
});

it('el menú emite la acción con la lista activa', () => {
	const panel = mountAnnotations(2);
	panel.moreSelected({ key: 'configure' });
	expect(panel.$emitted[0].event).toBe('configure');
	expect(panel.$emitted[0].args[0].Id).toBe(2);
});

describe('annotationsPanel: ficha del elemento');

it('no informa la lista salvo que se llegue desde una búsqueda', () => {
	const panel = mountAnnotations(1);
	panel.pick(panel.rows[0].item);
	expect(panel.selectedListName).toBe('');
	panel.query = 'Confirmar';
	panel.pick(panel.rows[0].item);
	expect(panel.selectedListName).toBe('Revisión CUE');
});

it('edita y elimina solo si la lista lo permite', () => {
	const panel = mountAnnotations(1);
	panel.selectedId = 1;
	expect(panel.canEditSelected).toBe(true);
	panel.selectedId = 15;
	expect(panel.canEditSelected).toBe(false);
});

it('eliminar emite el elemento y deja la ficha abierta hasta que se confirme', () => {
	const panel = mountAnnotations(1);
	panel.selectedId = 1;
	panel.removeSelected();
	expect(panel.selectedId).toBe(1);
	expect(panel.$emitted[0].event).toBe('remove');
	expect(panel.$emitted[0].args[0].Id).toBe(1);
});

function mountCommentWithBlocks(listId) {
	const panel = mountAnnotations(listId);
	panel.items[4].Blocks = [
		{ Id: 1, Author: 'Ana', AuthorEmail: 'ana@x.org', Text: 'Primero', Created: '9/06/2026 10:00', Updated: '9/06/2026 10:00', Mine: true },
		{ Id: 2, Author: 'Beto', AuthorEmail: 'beto@x.org', Text: 'Segundo', Created: '9/06/2026 11:00', Updated: '9/06/2026 11:00', Mine: false }
	];
	panel.selectedId = 8;
	return panel;
}

it('un comentario muestra sus bloques en orden y permite responder a quien edita la lista', () => {
	const panel = mountCommentWithBlocks(4);
	expect(panel.selectedBlocks.map(function (b) { return b.Text; })).toEqual(['Primero', 'Segundo']);
	expect(panel.canReply).toBe(true);
});

it('solo se editan los bloques propios, pero se eliminan también los ajenos', () => {
	const panel = mountCommentWithBlocks(4);
	const own = panel.selectedBlocks[0];
	const other = panel.selectedBlocks[1];
	expect(panel.canEditBlock(own)).toBe(true);
	expect(panel.canEditBlock(other)).toBe(false);
	expect(panel.canRemoveBlock(own)).toBe(true);
	expect(panel.canRemoveBlock(other)).toBe(true);
});

it('el único bloque de un comentario no se puede eliminar', () => {
	const panel = mountCommentWithBlocks(4);
	panel.items[4].Blocks = [panel.items[4].Blocks[0]];
	expect(panel.canRemoveBlock(panel.selectedBlocks[0])).toBe(false);
});

it('el título de la ficha lleva el mapa al elemento', () => {
	const panel = mountAnnotations(1);
	panel.selectedId = 2;
	panel.goToSelected();
	expect(panel.$emitted[0].event).toBe('goTo');
	expect(panel.$emitted[0].args[0].Id).toBe(2);
});

describe('annotationsPanel: modo recibidos');

it('tiene su propio título, sin selector de lista, y el menú solo descarga', () => {
	const panel = mountReceived(true);
	expect(panel.title).toBe('Comentarios recibidos');
	expect(panel.moreItems.map(function (i) { return i.key; })).toEqual(['download']);
});

it('cada fila indica quién envió y el estado', () => {
	const panel = mountReceived(true);
	expect(panel.rows[0].subtitle).toBe('De Lucía Pérez');
	expect(panel.rows[0].statusLabel).toBe('Nuevo');
	expect(panel.rows[2].statusLabel).toBe('Visto');
});

it('los botones de filtro traen la cantidad de cada estado', () => {
	const panel = mountReceived(true);
	expect(panel.statusFilters.map(function (f) { return f.label + ' ' + f.count; })).toEqual(['Todos 4', 'Nuevos 2', 'Vistos 1', 'Resueltos 1']);
});

it('filtrar por estado reduce la lista y el pie informa sobre lo filtrado', () => {
	const panel = mountReceived(true);
	panel.statusFilter = 'new';
	expect(panel.rows).toHaveLength(2);
	expect(panel.footerText).toBe('2 elementos');
});

it('la ficha ofrece pasar a los otros dos estados, y quien administra edita y elimina', () => {
	const panel = mountReceived(true);
	panel.selectedId = 11;
	expect(panel.statusActions.map(function (a) { return a.label; })).toEqual(['Marcar como visto', 'Marcar como resuelto']);
	expect(panel.canEditSelected).toBe(true);
	panel.changeStatus('seen');
	expect(panel.$emitted[0].event).toBe('changeStatus');
	expect(panel.$emitted[0].args[0].status).toBe('seen');
});

it('sin permiso de administración de la cartografía, no se edita lo recibido', () => {
	const panel = mountReceived(false);
	panel.selectedId = 11;
	expect(panel.canEditSelected).toBe(false);
});
