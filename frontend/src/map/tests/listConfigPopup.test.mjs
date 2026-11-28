import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import ListConfig from '@/map/components/popups/listConfig.vue';

function open(options) {
	setupWindow();
	const calls = [];
	const popup = mountLite(ListConfig, {});
	popup.$refs = { dialog: { show() { calls.push('show'); }, close() { calls.push('close'); } }, name: { focus() {}, select() {} } };
	const result = popup.show(options);
	return { popup: popup, calls: calls, result: result };
}

const CURRENT = { Id: 10, Name: 'Establecimientos educativos 2022' };
const OWNER = { Identifier: 'pablo@ejemplo.org', Name: 'Pablo De Grande' };

function existing(changes) {
	return Object.assign({
		Name: 'Relevamiento', Type: 'MARKER', Color: '#E91E63', WorkId: 20, WorkName: 'Radios censales 2022', Owner: OWNER, Permissions: []
	}, changes);
}

describe('listConfig: apertura');

it('una lista nueva se titula «Nueva lista» y no lleva cartografía base', () => {
	const ctx = open({ list: null, currentWork: CURRENT, settings: { Type: 'MARKER', Color: '#4CAF50', Owner: OWNER } });
	expect(ctx.popup.heading).toBe('Nueva lista');
	expect(ctx.popup.settings.WorkId).toBeNull();
	expect(ctx.popup.settings.Color).toBe('#4CAF50');
	expect(ctx.popup.activeTab).toBe('general');
});

it('una lista existente se titula «Editar lista» y conserva sus valores', () => {
	const ctx = open({ list: existing(), currentWork: CURRENT });
	expect(ctx.popup.heading).toBe('Editar lista');
	expect(ctx.popup.settings.Name).toBe('Relevamiento');
	expect(ctx.popup.settings.WorkId).toBe(20);
	expect(ctx.popup.workCaption).toBe('Radios censales 2022');
});

it('tiene dos solapas: General y Permisos', () => {
	const ctx = open({ list: null, currentWork: null });
	expect(ctx.popup.tabs.map(function (t) { return t.label; })).toEqual(['General', 'Permisos']);
});

it('ofrece los cinco tipos con los comentarios primero y las vistas al final, en plural', () => {
	const ctx = open({ list: null, currentWork: null });
	expect(ctx.popup.typeOptions.map(function (t) { return t.label; })).toEqual(['Comentarios', 'Marcadores', 'Líneas', 'Zonas', 'Vistas']);
});

describe('listConfig: cartografía base');

it('con otra cartografía abierta, ofrece establecerla como base', () => {
	const ctx = open({ list: existing(), currentWork: CURRENT });
	expect(ctx.popup.canSetCurrentWork).toBe(true);
	ctx.popup.settings.SetWork(ctx.popup.currentWork);
	expect(ctx.popup.settings.WorkId).toBe(10);
	expect(ctx.popup.canSetCurrentWork).toBe(false);
});

it('sin cartografía abierta no se puede establecer una', () => {
	const ctx = open({ list: existing({ WorkId: null, WorkName: null }), currentWork: null });
	expect(ctx.popup.canSetCurrentWork).toBe(false);
});

it('si la cartografía base ya no está publicada, se informa en lugar del nombre', () => {
	const ctx = open({ list: existing({ WorkName: null }), currentWork: null });
	expect(ctx.popup.workCaption).toBe('Cartografía no disponible');
});

describe('listConfig: tipo');

it('en una lista existente el tipo se informa como etiqueta y no se cambia', () => {
	const ctx = open({ list: existing(), currentWork: null });
	expect(ctx.popup.settings.typeLocked).toBe(true);
	expect(ctx.popup.typeName).toBe('Marcadores');
	expect(ctx.popup.typeIcon).toBe('fas fa-map-marker-alt');
});

it('una lista nueva sin tipo definido permite elegirlo; creada desde un elemento, lo informa como etiqueta', () => {
	expect(open({ list: null, currentWork: null }).popup.settings.typeLocked).toBe(false);
	const locked = open({ list: null, currentWork: null, settings: { LockedType: 'LINE' } });
	expect(locked.popup.settings.typeLocked).toBe(true);
	expect(locked.popup.typeName).toBe('Líneas');
});

it('ofrece el amarillo de los comentarios entre los colores, también para sus listas', () => {
	const ctx = open({ list: null, currentWork: null, settings: { LockedType: 'COMMENT' } });
	expect(ctx.popup.colors[0]).toBe('#F5B800');
	expect(ctx.popup.settings.Color).toBe('#F5B800');
});

describe('listConfig: guardar');

it('sin nombre no cierra, muestra los errores y vuelve a la solapa General', () => {
	const ctx = open({ list: null, currentWork: null });
	ctx.popup.activeTab = 'permissions';
	ctx.popup.onSave();
	expect(ctx.popup.showErrors).toBe(true);
	expect(ctx.popup.activeTab).toBe('general');
	expect(ctx.calls).toEqual(['show']);
});

it('con datos válidos resuelve el resultado y cierra', () => {
	const ctx = open({ list: null, currentWork: CURRENT, settings: { Type: 'LINE', Color: '#4CAF50' } });
	ctx.popup.settings.Name = ' Zona sur ';
	ctx.popup.onSave();
	expect(ctx.calls).toEqual(['show', 'close']);
	return ctx.result.then(function (value) {
		expect(value.Name).toBe('Zona sur');
		expect(value.Type).toBe('LINE');
		expect(value.Color).toBe('#4CAF50');
		expect(value.WorkId).toBeNull();
	});
});

it('cancelar resuelve null y cierra', () => {
	const ctx = open({ list: null, currentWork: null });
	ctx.popup.onCancel();
	expect(ctx.calls).toEqual(['show', 'close']);
	return ctx.result.then(function (value) {
		expect(value).toBeNull();
	});
});

describe('listConfig: permisos');

it('la propietaria figura con su nombre y correo', () => {
	const ctx = open({ list: existing(), currentWork: null });
	expect(ctx.popup.permissionCaption(ctx.popup.settings.Owner)).toBe('Pablo De Grande (pablo@ejemplo.org)');
});

it('agregar suma a la persona y limpia el campo', () => {
	const ctx = open({ list: null, currentWork: null, settings: { Owner: OWNER } });
	ctx.popup.newPermissionEmail = 'lucia@ejemplo.org';
	ctx.popup.newPermissionRole = 'edit';
	ctx.popup.addPermission();
	expect(ctx.popup.settings.Permissions).toHaveLength(1);
	expect(ctx.popup.settings.Permissions[0].Role).toBe('edit');
	expect(ctx.popup.newPermissionEmail).toBe('');
	expect(ctx.popup.permissionError).toBe('');
});

it('agregar a quien ya tiene acceso muestra el error y conserva lo escrito', () => {
	const ctx = open({ list: existing({ Permissions: [{ Identifier: 'marta@ejemplo.org', Name: 'Marta', Role: 'view' }] }), currentWork: null });
	ctx.popup.newPermissionEmail = 'marta@ejemplo.org';
	ctx.popup.addPermission();
	expect(ctx.popup.permissionError).toBe('La persona ya tiene acceso a la lista.');
	expect(ctx.popup.newPermissionEmail).toBe('marta@ejemplo.org');
});

it('un texto que no es un correo electrónico se informa en el popup y no se agrega', () => {
	const ctx = open({ list: null, currentWork: null });
	ctx.popup.newPermissionEmail = 'lucia';
	ctx.popup.addPermission();
	expect(ctx.popup.permissionError).toBe('El correo electrónico indicado no es válido.');
	expect(ctx.popup.settings.Permissions).toHaveLength(0);
	expect(ctx.popup.newPermissionEmail).toBe('lucia');
});

it('la descripción acompaña al nivel elegido', () => {
	const ctx = open({ list: null, currentWork: null });
	ctx.popup.newPermissionRole = 'edit';
	expect(ctx.popup.newPermissionRoleDescription).toBe('Agrega, modifica y elimina elementos, pero no agrega a otras personas.');
	expect(ctx.popup.roles.map(function (r) { return r.label; })).toEqual(['Puede ver', 'Puede editar', 'Puede administrar']);
});
