import { describe, it, expect } from './_harness.mjs';
import ReceptionPolicy from '@/map/classes/ReceptionPolicy';

describe('ReceptionPolicy');

it('por defecto está deshabilitada, con puntos y comentarios como tipos, y sin aviso por correo', () => {
	const policy = new ReceptionPolicy();
	expect(policy.Enabled).toBe(false);
	expect(policy.Types).toEqual(['MARKER', 'COMMENT']);
	expect(policy.NotifyByEmail).toBe(false);
});

it('deshabilitada, el botón «Comentar» no aparece aunque haya tipos', () => {
	const policy = new ReceptionPolicy({ Enabled: false, Types: ['MARKER', 'COMMENT'] });
	expect(policy.ButtonVisible()).toBe(false);
	expect(policy.MenuTypes()).toEqual([]);
});

it('habilitada, el menú ofrece solo los tipos habilitados y en el orden del menú de anotaciones', () => {
	const policy = new ReceptionPolicy({ Enabled: true, Types: ['COMMENT', 'POLYGON', 'MARKER'] });
	expect(policy.MenuTypes()).toEqual(['COMMENT', 'MARKER', 'POLYGON']);
	expect(policy.AllowsType('LINE')).toBe(false);
	expect(policy.ButtonVisible()).toBe(true);
});

it('habilitada sin ningún tipo, el botón no aparece', () => {
	const policy = new ReceptionPolicy({ Enabled: true, Types: [] });
	expect(policy.ButtonVisible()).toBe(false);
});

it('ver los elementos recibidos exige recepción habilitada y ser quien administra la cartografía', () => {
	const policy = new ReceptionPolicy({ Enabled: true });
	expect(policy.CanSeeReceived(true)).toBe(true);
	expect(policy.CanSeeReceived(false)).toBe(false);
	expect(new ReceptionPolicy({ Enabled: false }).CanSeeReceived(true)).toBe(false);
});

it('la política recibida no comparte el arreglo de tipos con el original', () => {
	const types = ['MARKER'];
	const policy = new ReceptionPolicy({ Enabled: true, Types: types });
	types.push('LINE');
	expect(policy.Types).toEqual(['MARKER']);
});
