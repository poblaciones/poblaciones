import { describe, it, expect } from './_harness.mjs';
import AnnotationLists from '@/map/classes/AnnotationLists';

function makeLists() {
	return new AnnotationLists([
		{ Id: 1, Name: 'Relevamiento', Role: 'owner', Type: 'MARKER', Color: '#2196F3', WorkId: 10 },
		{ Id: 2, Name: 'Observaciones', Role: 'owner', Type: 'COMMENT', Color: '#F5B800', WorkId: 10 },
		{ Id: 3, Name: 'Radios dudosos', Role: 'owner', Type: 'POLYGON', Color: '#E91E63', WorkId: 20 },
		{ Id: 4, Name: 'Revisión CUE', Role: 'edit', Type: 'MARKER', Color: '#4CAF50', WorkId: 10 },
		{ Id: 5, Name: 'Encuesta barrial', Role: 'view', Type: 'COMMENT', Color: '#F5B800', WorkId: null },
		{ Id: 6, Name: 'Administrada', Role: 'admin', Type: 'LINE', Color: '#9C27B0', WorkId: 10 }
	]);
}

describe('AnnotationLists: permisos');

it('puede ver no edita ni administra', () => {
	const lists = makeLists();
	const list = lists.Find(5);
	expect(lists.CanEdit(list)).toBe(false);
	expect(lists.CanAdminister(list)).toBe(false);
});

it('puede editar agrega contenido pero no invita ni configura', () => {
	const lists = makeLists();
	const list = lists.Find(4);
	expect(lists.CanEdit(list)).toBe(true);
	expect(lists.CanAdminister(list)).toBe(false);
});

it('puede administrar edita e invita, pero no elimina la lista', () => {
	const lists = makeLists();
	const list = lists.Find(6);
	expect(lists.CanEdit(list)).toBe(true);
	expect(lists.CanAdminister(list)).toBe(true);
	expect(lists.CanDelete(list)).toBe(false);
});

it('la persona propietaria puede todo y no puede dejar de ver su lista', () => {
	const lists = makeLists();
	const list = lists.Find(1);
	expect(lists.CanEdit(list)).toBe(true);
	expect(lists.CanAdminister(list)).toBe(true);
	expect(lists.CanDelete(list)).toBe(true);
	expect(lists.CanStopViewing(list)).toBe(false);
});

it('las listas compartidas se pueden dejar de ver', () => {
	const lists = makeLists();
	expect(lists.CanStopViewing(lists.Find(4))).toBe(true);
	expect(lists.RoleLabel(lists.Find(4))).toBe('Puede editar');
});

describe('AnnotationLists: agrupación');

it('dentro de cada grupo, los comentarios van primero y luego marcadores, líneas y zonas', () => {
	const groups = makeLists().Groups();
	expect(groups[0].Lists.map(function (l) { return l.Id; })).toEqual([2, 1, 3]);
	expect(groups[1].Lists.map(function (l) { return l.Id; })).toEqual([5, 4, 6]);
});

it('agrupa en «Mis listas» y «Compartidas conmigo» y omite grupos vacíos', () => {
	const lists = makeLists();
	const groups = lists.Groups();
	expect(groups.map(function (g) { return g.Title; })).toEqual(['Mis listas', 'Compartidas conmigo']);
	expect(groups[0].Lists).toHaveLength(3);
	expect(groups[1].Lists).toHaveLength(3);
	const onlyMine = new AnnotationLists([{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER' }]);
	expect(onlyMine.Groups().map(function (g) { return g.Key; })).toEqual(['mine']);
});

describe('AnnotationLists: lista activa');

it('sin activar nada, la activa es la primera propia en el orden del selector (comentarios primero)', () => {
	const lists = makeLists();
	expect(lists.Active().Id).toBe(2);
});

it('recuerda la última lista activada', () => {
	const lists = makeLists();
	lists.Activate(2);
	expect(lists.Active().Id).toBe(2);
});

it('activar una lista inexistente conserva la activa', () => {
	const lists = makeLists();
	lists.Activate(2);
	expect(lists.Activate(99)).toBeNull();
	expect(lists.Active().Id).toBe(2);
});

it('al eliminar la lista activa vuelve a la primera propia', () => {
	const lists = makeLists();
	lists.Activate(2);
	lists.Remove(2);
	expect(lists.Active().Id).toBe(1);
	expect(lists.Find(2)).toBeNull();
});

it('sin listas propias, la activa por defecto es la primera disponible', () => {
	const lists = new AnnotationLists([{ Id: 5, Name: 'Encuesta', Role: 'view' }]);
	expect(lists.Active().Id).toBe(5);
});

it('sin ninguna lista, no hay activa', () => {
	expect(new AnnotationLists([]).Active()).toBeNull();
});

describe('AnnotationLists: lista para elementos nuevos');

it('usa la última lista activa, aunque no haya panel abierto', () => {
	const lists = makeLists();
	lists.Activate(2);
	expect(lists.ListForNewItem().Id).toBe(2);
});

it('si la activa es de solo lectura, usa la primera editable, empezando por las propias', () => {
	const lists = makeLists();
	lists.Activate(5);
	expect(lists.ListForNewItem().Id).toBe(1);
});

it('sin listas editables, no hay destino', () => {
	const lists = new AnnotationLists([{ Id: 5, Name: 'Encuesta', Role: 'view' }]);
	expect(lists.ListForNewItem()).toBeNull();
});

it('las listas editables ofrecen primero las propias', () => {
	const lists = makeLists();
	expect(lists.Editable().map(function (l) { return l.Id; })).toEqual([1, 2, 3, 4, 6]);
});

describe('AnnotationLists: cartografía base');

it('devuelve la cartografía de la lista si difiere de la actual', () => {
	const lists = makeLists();
	expect(lists.WorkToOpen(lists.Find(3), 10)).toBe(20);
});

it('no salta si la lista ya está en su cartografía o no tiene una', () => {
	const lists = makeLists();
	expect(lists.WorkToOpen(lists.Find(1), 10)).toBeNull();
	expect(lists.WorkToOpen(lists.Find(5), 10)).toBeNull();
});

describe('AnnotationLists: un tipo por lista');

it('una lista admite solo su tipo', () => {
	const lists = makeLists();
	expect(lists.Accepts(lists.Find(1), 'MARKER')).toBe(true);
	expect(lists.Accepts(lists.Find(1), 'POLYGON')).toBe(false);
});

it('las listas editables para un tipo excluyen las de otro tipo y las de solo lectura', () => {
	const lists = new AnnotationLists([
		{ Id: 1, Name: 'Marcadores', Role: 'owner', Type: 'MARKER' },
		{ Id: 2, Name: 'Zonas', Role: 'owner', Type: 'POLYGON' },
		{ Id: 3, Name: 'Ajena de solo lectura', Role: 'view', Type: 'POLYGON' }
	]);
	expect(lists.Editable('POLYGON').map(function (l) { return l.Id; })).toEqual([2]);
	expect(lists.Editable('MARKER').map(function (l) { return l.Id; })).toEqual([1]);
});

it('la lista para un elemento nuevo respeta el tipo: si la activa es de otro, usa una del tipo', () => {
	const lists = new AnnotationLists([
		{ Id: 1, Name: 'Marcadores', Role: 'owner', Type: 'MARKER' },
		{ Id: 2, Name: 'Líneas', Role: 'owner', Type: 'LINE' }
	]);
	lists.Activate(1);
	expect(lists.ListForNewItem('MARKER').Id).toBe(1);
	expect(lists.ListForNewItem('LINE').Id).toBe(2);
});

it('sin ninguna lista del tipo, no hay destino', () => {
	const lists = new AnnotationLists([{ Id: 1, Name: 'Marcadores', Role: 'owner', Type: 'MARKER' }]);
	expect(lists.ListForNewItem('LINE')).toBeNull();
});

describe('AnnotationLists: colores y listas por defecto');

it('el color siguiente es el primero de la paleta que no usa ninguna lista', () => {
	const lists = new AnnotationLists([
		{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: '#E53935' },
		{ Id: 2, Name: 'B', Role: 'owner', Type: 'LINE', Color: '#2196F3' }
	]);
	expect(lists.NextColor()).toBe('#8E24AA');
});

it('un color en minúsculas, como lo devuelve el servidor, cuenta como usado', () => {
	const lists = new AnnotationLists([{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: '#e53935' }]);
	expect(lists.NextColor()).toBe('#2196F3');
});

it('la lista por defecto de cada tipo se llama «Mis …»; la de comentarios es amarilla', () => {
	const lists = new AnnotationLists([]);
	expect(lists.DefaultListFor('COMMENT')).toEqual({ Name: 'Mis comentarios', Type: 'COMMENT', Color: '#F5B800', WorkId: null, Permissions: [] });
	expect(lists.DefaultListFor('MARKER').Name).toBe('Mis marcadores');
	expect(lists.DefaultListFor('LINE').Name).toBe('Mis líneas');
	expect(lists.DefaultListFor('POLYGON').Name).toBe('Mis zonas');
});

it('las listas por defecto tienen colores fijos: marcadores en rojo, líneas en azul y zonas en violeta', () => {
	const lists = new AnnotationLists([{ Id: 1, Name: 'A', Role: 'owner', Type: 'MARKER', Color: '#E53935' }]);
	expect(lists.DefaultListFor('MARKER').Color).toBe('#E53935');
	expect(lists.DefaultListFor('LINE').Color).toBe('#2196F3');
	expect(lists.DefaultListFor('POLYGON').Color).toBe('#8E24AA');
});

describe('AnnotationLists: reemplazo');

it('reemplazar una lista conserva su posición y no cambia las demás', () => {
	const lists = makeLists();
	lists.Replace({ Id: 2, Name: 'Renombrada', Role: 'owner', WorkId: 10 });
	expect(lists.lists.map(function (list) { return list.Id; })).toEqual([1, 2, 3, 4, 5, 6]);
	expect(lists.Find(2).Name).toBe('Renombrada');
	expect(lists.Find(1).Name).toBe('Relevamiento');
});

describe('AnnotationLists: lista recordada');

it('activar una lista distinta avisa una sola vez', () => {
	const lists = new AnnotationLists([{ Id: 1, Role: 'owner', Type: 'MARKER' }, { Id: 2, Role: 'owner', Type: 'LINE' }]);
	const notified = [];
	lists.onActivated = function (id) { notified.push(id); };
	lists.Activate(2);
	lists.Activate(2);
	lists.Activate(99);
	expect(notified).toEqual([2]);
});

it('restaurar una lista recordada no avisa y solo vale si no se eligió otra', () => {
	const lists = new AnnotationLists([{ Id: 1, Role: 'owner', Type: 'MARKER' }, { Id: 2, Role: 'owner', Type: 'LINE' }]);
	const notified = [];
	lists.onActivated = function (id) { notified.push(id); };
	lists.Restore(2);
	expect(lists.Active().Id).toBe(2);
	lists.Restore(1);
	expect(lists.Active().Id).toBe(2);
	expect(notified).toEqual([]);
});

it('una lista recordada que ya no existe se ignora', () => {
	const lists = new AnnotationLists([{ Id: 1, Role: 'owner', Type: 'MARKER' }]);
	lists.Restore(55);
	expect(lists.Active().Id).toBe(1);
});
