import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import ConfirmAction from '@/map/components/popups/confirmAction.vue';

function open(options) {
	setupWindow();
	const calls = [];
	const popup = mountLite(ConfirmAction, {});
	popup.$refs = { dialog: { show() { calls.push('show'); }, close() { calls.push('close'); } } };
	const result = popup.show(options);
	return { popup: popup, calls: calls, result: result };
}

describe('confirmAction');

it('muestra título, texto y pregunta, con «Aceptar» por defecto', () => {
	const ctx = open({ title: 'Eliminar lista', text: 'Se eliminará «A».', question: 'No se puede deshacer.' });
	expect(ctx.popup.title).toBe('Eliminar lista');
	expect(ctx.popup.question).toBe('No se puede deshacer.');
	expect(ctx.popup.confirmText).toBe('Aceptar');
	expect(ctx.calls).toEqual(['show']);
});

it('confirmar cierra y resuelve verdadero', () => {
	const ctx = open({ title: 'T', text: 'x' });
	ctx.popup.answer(true);
	expect(ctx.calls).toEqual(['show', 'close']);
	return ctx.result.then(function (value) {
		expect(value).toBe(true);
	});
});

it('cancelar o cerrar el diálogo resuelve falso, una sola vez', () => {
	const ctx = open({ title: 'T', text: 'x' });
	ctx.popup.onHidden();
	ctx.popup.answer(true);
	return ctx.result.then(function (value) {
		expect(value).toBe(false);
	});
});
