import { describe, it, expect } from './_harness.mjs';
import AdminLinks from '@/common/widgets/AdminLinks.vue';

function showStudio(isAdmin, configuration) {
	globalThis.window = { Context: { Configuration: configuration } };
	return AdminLinks.computed.showStudio.call({ isAdmin });
}

describe('AdminLinks: botón Contenidos');

it('se ofrece al administrador con los contenidos habilitados', () => {
	expect(showStudio(true, { ContentEnabled: true })).toBe(true);
});

it('no se ofrece sin privilegio de administrador', () => {
	expect(showStudio(false, { ContentEnabled: true })).toBe(false);
});

it('no se ofrece con los contenidos deshabilitados o sin configuración', () => {
	expect(showStudio(true, { ContentEnabled: false })).toBe(false);
	expect(showStudio(true, null)).toBe(false);
});
