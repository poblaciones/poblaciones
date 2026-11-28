import { describe, it, expect } from './_harness.mjs';
import { setupBackoffice, mountLite } from './fixtures.mjs';
import Reception from '@/backoffice/views/Customize/Reception.vue';

function setup(options) {
	const browser = setupBackoffice('P');
	const settings = options || {};
	const loaded = settings.policy || { Enabled: false, Types: ['MARKER', 'COMMENT'], NotifyByEmail: false };
	const work = {
		CanAdmin() { return settings.canAdmin !== false; },
		GetReception() { return Promise.resolve(loaded); },
		UpdateReception() { return Promise.resolve(); }
	};
	browser.window.Context.CurrentWork = work;
	const refs = {
		invoker: {
			messages: [],
			saved: [],
			doMessage(message, context, method) {
				this.messages.push(message);
				return method.call(context);
			},
			doSave(...args) { this.saved.push(args); return Promise.resolve(); }
		}
	};
	const vm = mountLite(Reception, { mocks: { $refs: refs } });
	return { vm: vm, work: work, refs: refs, loaded: loaded };
}

describe('Customize/Reception: carga');

it('al montarse consulta la política y la deja editable', () => {
	const { vm, refs, loaded } = setup();
	return vm.load().then(function () {
		expect(refs.invoker.messages).toEqual(['Consultando la recepción']);
		expect(vm.Policy === loaded).toBeTruthy();
	});
});

it('ofrece los cuatro tipos, con los comentarios primero', () => {
	const { vm } = setup();
	expect(vm.typeOptions.map(function (option) { return option.Key; })).toEqual(['COMMENT', 'MARKER', 'LINE', 'POLYGON']);
});

describe('Customize/Reception: permisos');

it('quien administra la cartografía puede cambiar la política', () => {
	const { vm } = setup({ canAdmin: true });
	expect(vm.canAdmin).toBe(true);
});

it('quien no administra la ve sin poder cambiarla', () => {
	const { vm } = setup({ canAdmin: false });
	expect(vm.canAdmin).toBe(false);
});

describe('Customize/Reception: guardado');

it('un cambio válido se guarda con la política completa', () => {
	const { vm, refs, work } = setup();
	return vm.load().then(function () {
		vm.Policy.Enabled = true;
		return vm.save();
	}).then(function () {
		expect(refs.invoker.saved).toHaveLength(1);
		expect(refs.invoker.saved[0][0] === work).toBeTruthy();
		expect(refs.invoker.saved[0][1] === work.UpdateReception).toBeTruthy();
		expect(refs.invoker.saved[0][2].Enabled).toBe(true);
		expect(vm.typesError).toBe('');
	});
});

it('habilitada y sin ningún tipo no se guarda y se informa el motivo', () => {
	const { vm, refs } = setup({ policy: { Enabled: true, Types: [], NotifyByEmail: false } });
	return vm.load().then(function () {
		return vm.save();
	}).then(function () {
		expect(refs.invoker.saved).toHaveLength(0);
		expect(vm.typesError).toBe('Los cambios no se guardaron: para recibir elementos debe haber al menos un tipo habilitado.');
	});
});

it('deshabilitada y sin tipos sí se guarda', () => {
	const { vm, refs } = setup({ policy: { Enabled: false, Types: [], NotifyByEmail: false } });
	return vm.load().then(function () {
		return vm.save();
	}).then(function () {
		expect(refs.invoker.saved).toHaveLength(1);
	});
});

it('al volver a haber un tipo se guarda y desaparece el aviso', () => {
	const { vm, refs } = setup({ policy: { Enabled: true, Types: [], NotifyByEmail: false } });
	return vm.load().then(function () {
		return vm.save();
	}).then(function () {
		vm.Policy.Types = ['LINE'];
		return vm.save();
	}).then(function () {
		expect(refs.invoker.saved).toHaveLength(1);
		expect(vm.typesError).toBe('');
	});
});
