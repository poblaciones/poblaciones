import { describe, it, expect } from './_harness.mjs';
import AnnotationListSettings from '@/map/classes/AnnotationListSettings';
import AnnotationTypes from '@/map/classes/AnnotationTypes';

const OWNER = { Identifier: 'pablo@ejemplo.org', Name: 'Pablo De Grande' };

function existing() {
	return {
		Name: 'Relevamiento',
		Type: 'MARKER',
		Color: '#E91E63',
		WorkId: 10,
		WorkName: 'Escuelas',
		Owner: OWNER,
		Permissions: [{ Identifier: 'marta@ejemplo.org', Name: 'Marta Gil', Role: 'edit' }]
	};
}

describe('AnnotationListSettings: valores iniciales');

it('una lista nueva arranca sin nombre, sin cartografía base y con el tipo, el color y la propietaria indicados', () => {
	const settings = new AnnotationListSettings(null, { Type: 'LINE', Color: '#4CAF50', Owner: OWNER });
	expect(settings.isNew).toBe(true);
	expect(settings.Name).toBe('');
	expect(settings.Type).toBe('LINE');
	expect(settings.Color).toBe('#4CAF50');
	expect(settings.WorkId).toBeNull();
	expect(settings.Owner).toEqual(OWNER);
	expect(settings.Permissions).toEqual([]);
});

it('sin indicaciones, una lista nueva es de marcadores con el primer color', () => {
	const settings = new AnnotationListSettings(null);
	expect(settings.Type).toBe('MARKER');
	expect(settings.Color).toBe(AnnotationTypes.LIST_COLORS[0]);
});

it('una lista existente conserva sus valores', () => {
	const settings = new AnnotationListSettings(existing());
	expect(settings.isNew).toBe(false);
	expect(settings.WorkId).toBe(10);
	expect(settings.WorkName).toBe('Escuelas');
	expect(settings.Color).toBe('#E91E63');
	expect(settings.typeLocked).toBe(true);
});

it('el borrador no comparte las personas con el original', () => {
	const source = existing();
	const settings = new AnnotationListSettings(source);
	settings.Permissions[0].Role = 'admin';
	expect(source.Permissions[0].Role).toBe('edit');
});

describe('AnnotationListSettings: tipo y color');

it('una lista nueva de comentarios arranca amarilla, y se puede cambiar el color', () => {
	const settings = new AnnotationListSettings(null, { Type: 'COMMENT' });
	expect(settings.Color).toBe(AnnotationTypes.COMMENT_COLOR);
	settings.SetColor('#E53935');
	expect(settings.Color).toBe('#E53935');
});

it('pasar a comentarios cambia al amarillo y volver a otro tipo, al primer color de la paleta', () => {
	const settings = new AnnotationListSettings(null, { Type: 'MARKER', Color: '#4CAF50' });
	settings.SetType('LINE');
	expect(settings.Color).toBe('#4CAF50');
	settings.SetType('COMMENT');
	expect(settings.Color).toBe(AnnotationTypes.COMMENT_COLOR);
	settings.SetType('POLYGON');
	expect(settings.Type).toBe('POLYGON');
	expect(settings.Color).toBe(AnnotationTypes.LIST_COLORS[0]);
});

it('solo acepta los colores que se ofrecen', () => {
	const settings = new AnnotationListSettings(null);
	settings.SetColor('#8E24AA');
	expect(settings.Color).toBe('#8E24AA');
	settings.SetColor('#123456');
	expect(settings.Color).toBe('#8E24AA');
	settings.SetColor(AnnotationTypes.COMMENT_COLOR);
	expect(settings.Color).toBe(AnnotationTypes.COMMENT_COLOR);
});

it('el tipo de una lista existente queda fijo', () => {
	const settings = new AnnotationListSettings(existing());
	expect(settings.typeLocked).toBe(true);
	settings.SetType('LINE');
	expect(settings.Type).toBe('MARKER');
});

it('creada desde el alta de un elemento, el tipo es el del elemento y no se cambia', () => {
	const settings = new AnnotationListSettings(null, { Type: 'MARKER', LockedType: 'POLYGON' });
	expect(settings.Type).toBe('POLYGON');
	settings.SetType('LINE');
	expect(settings.Type).toBe('POLYGON');
});

describe('AnnotationListSettings: cartografía base');

it('se quita y se fija la cartografía abierta', () => {
	const settings = new AnnotationListSettings(existing());
	settings.ClearWork();
	expect(settings.WorkId).toBeNull();
	expect(settings.WorkName).toBe('');
	settings.SetWork({ Id: 30, Name: 'Hospitales' });
	expect(settings.WorkId).toBe(30);
	expect(settings.WorkName).toBe('Hospitales');
});

describe('AnnotationListSettings: validación');

it('exige nombre', () => {
	const settings = new AnnotationListSettings(null);
	expect(settings.Errors()).toEqual(['El nombre es obligatorio.']);
	settings.Name = '   ';
	expect(settings.IsValid()).toBe(false);
	settings.Name = 'Zona sur';
	expect(settings.IsValid()).toBe(true);
});

describe('AnnotationListSettings: permisos');

it('agrega a una persona con el nivel elegido', () => {
	const settings = new AnnotationListSettings(existing());
	const result = settings.AddPermission('  lucia@ejemplo.org ', 'view');
	expect(result.Ok).toBe(true);
	expect(settings.Permissions).toHaveLength(2);
	expect(settings.Permissions[1].Identifier).toBe('lucia@ejemplo.org');
	expect(settings.Permissions[1].Role).toBe('view');
});

it('no agrega dos veces a la misma persona, sin distinguir mayúsculas', () => {
	const settings = new AnnotationListSettings(existing());
	const result = settings.AddPermission('MARTA@ejemplo.org', 'view');
	expect(result.Ok).toBe(false);
	expect(result.Error).toBe('La persona ya tiene acceso a la lista.');
	expect(settings.Permissions).toHaveLength(1);
});

it('no agrega a la propietaria, que ya administra la lista', () => {
	const settings = new AnnotationListSettings(existing());
	const result = settings.AddPermission('Pablo@Ejemplo.org', 'edit');
	expect(result.Error).toBe('La persona propietaria ya administra la lista.');
	expect(settings.Permissions).toHaveLength(1);
});

it('rechaza un correo en blanco y un nivel inválido', () => {
	const settings = new AnnotationListSettings(existing());
	expect(settings.AddPermission('   ', 'view').Error).toBe('Indicar un correo electrónico.');
	expect(settings.AddPermission('x@ejemplo.org', 'owner').Error).toBe('Elegir un nivel de acceso.');
	expect(settings.Permissions).toHaveLength(1);
});

it('rechaza lo que no tiene forma de correo, como un nombre de usuario', () => {
	const settings = new AnnotationListSettings(existing());
	['lucia', 'lucia@', '@ejemplo.org', 'lucia@ejemplo', 'lu cia@ejemplo.org'].forEach(function (text) {
		const result = settings.AddPermission(text, 'view');
		expect(result.Ok).toBe(false);
		expect(result.Error).toBe('El correo electrónico indicado no es válido.');
	});
	expect(settings.Permissions).toHaveLength(1);
});

it('cambia el nivel de una persona y no acepta niveles fuera de los tres', () => {
	const settings = new AnnotationListSettings(existing());
	settings.SetRole('marta@ejemplo.org', 'admin');
	expect(settings.Permissions[0].Role).toBe('admin');
	settings.SetRole('marta@ejemplo.org', 'owner');
	expect(settings.Permissions[0].Role).toBe('admin');
});

it('quita a una persona', () => {
	const settings = new AnnotationListSettings(existing());
	settings.RemovePermission('Marta@ejemplo.org');
	expect(settings.Permissions).toEqual([]);
});

it('los tres niveles tienen rótulo y descripción', () => {
	AnnotationListSettings.INVITE_ROLES.forEach(function (role) {
		expect(!!AnnotationListSettings.INVITE_ROLE_LABELS[role]).toBe(true);
		expect(!!AnnotationListSettings.INVITE_ROLE_DESCRIPTIONS[role]).toBe(true);
	});
});

describe('AnnotationListSettings: resultado');

it('entrega nombre recortado, tipo, color, cartografía y una copia de las personas, sin la propietaria', () => {
	const settings = new AnnotationListSettings(existing());
	settings.Name = '  Relevamiento norte ';
	const result = settings.Result();
	expect(result.Name).toBe('Relevamiento norte');
	expect(result.Type).toBe('MARKER');
	expect(result.Color).toBe('#E91E63');
	expect(result.WorkId).toBe(10);
	expect(result.Permissions).toHaveLength(1);
	result.Permissions[0].Role = 'admin';
	expect(settings.Permissions[0].Role).toBe('edit');
});
