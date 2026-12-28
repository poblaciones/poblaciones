import { describe, it, expect } from './_harness.mjs';
import Context from '../classes/Context.js';

function contextWith(privileges) {
	const context = new Context();
	context.User = { Privileges: privileges };
	return context;
}

describe('Context');

it('solo el administrador es IsAdmin', () => {
	expect(['A', 'E', 'L', 'P'].map((privileges) => contextWith(privileges).IsAdmin())).toEqual([true, false, false, false]);
});

it('CanAccessAdminSite admite administradores, editores y lectores', () => {
	expect(['A', 'E', 'L', 'P'].map((privileges) => contextWith(privileges).CanAccessAdminSite())).toEqual([true, true, true, false]);
});
