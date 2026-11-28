import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import CommentSend from '@/map/components/popups/commentSend.vue';
import err from '@/common/framework/err';

function open(overrides) {
	setupWindow();
	const sent = [];
	const captchaCalls = [];
	const loaded = [];
	const options = Object.assign({
		Type: 'MARKER',
		WorkName: 'Establecimientos educativos 2022',
		AuthorName: 'Marta Gil',
		UserName: 'Lucía Pérez',
		Logged: false,
		CaptchaSolved: false,
		Geometry: { Lat: -34.5, Lon: -60.5 },
		loadCaptcha() { loaded.push('load'); return Promise.resolve({ Solved: false, Question: '¿Cuánto es 3 + 4?' }); },
		solveCaptcha(answer) { captchaCalls.push(answer); return Promise.resolve(); },
		send(payload) { sent.push(payload); return Promise.resolve(); }
	}, overrides || {});
	const popup = mountLite(CommentSend, {});
	popup.$refs = { dialog: { show() {}, close() {} }, title: { focus() {} } };
	const promise = popup.show(options);
	return { promise: promise, popup: popup, sent: sent, captchaCalls: captchaCalls, loaded: loaded };
}

describe('commentSend: verificación');

it('sin sesión y sin verificación previa, pide el captcha y no permite enviar', () => {
	const ctx = open();
	expect(ctx.popup.submission.RequiresCaptcha()).toBe(true);
	expect(ctx.popup.canSend).toBe(false);
});

it('sin sesión muestra la pregunta del servidor al abrirse', () => {
	const ctx = open();
	return Promise.resolve().then(function () {
		expect(ctx.loaded).toHaveLength(1);
		expect(ctx.popup.captchaQuestion).toBe('¿Cuánto es 3 + 4?');
	});
});

it('responder correctamente habilita el envío y envía la respuesta recortada', () => {
	const ctx = open();
	return Promise.resolve().then(function () {
		ctx.popup.captchaAnswer = ' 7 ';
		expect(ctx.popup.canSolveCaptcha).toBe(true);
		return ctx.popup.solveCaptcha();
	}).then(function () {
		expect(ctx.captchaCalls).toEqual(['7']);
		expect(ctx.popup.canSend).toBe(true);
	});
});

it('sin respuesta escrita no se puede verificar', () => {
	const ctx = open();
	return Promise.resolve().then(function () {
		expect(ctx.popup.canSolveCaptcha).toBe(false);
	});
});

it('si el servidor informa la sesión ya verificada, no se pide nada', () => {
	const ctx = open({ loadCaptcha() { return Promise.resolve({ Solved: true, Question: '' }); } });
	return Promise.resolve().then(function () {
		expect(ctx.popup.submission.RequiresCaptcha()).toBe(false);
	});
});

it('si la sesión ya fue verificada o hay un usuario con sesión, no se pide', () => {
	expect(open({ CaptchaSolved: true }).popup.submission.RequiresCaptcha()).toBe(false);
	expect(open({ Logged: true }).popup.submission.RequiresCaptcha()).toBe(false);
});

it('si la respuesta es incorrecta, informa el error, pide otra pregunta y no habilita el envío', () => {
	const ctx = open({ solveCaptcha() { return Promise.reject(new Error('incorrecta')); } });
	err.calls.length = 0;
	return Promise.resolve().then(function () {
		ctx.popup.captchaAnswer = '1';
		return ctx.popup.solveCaptcha();
	}).then(function () {
		expect(ctx.loaded).toHaveLength(2);
		expect(ctx.popup.captchaAnswer).toBe('');
		expect(ctx.popup.canSend).toBe(false);
		expect(ctx.popup.solvingCaptcha).toBe(false);
		expect(err.calls).toHaveLength(1);
	});
});

describe('commentSend: envío');

it('exige un título', () => {
	const ctx = open({ CaptchaSolved: true });
	return ctx.popup.send().then(function () {
		expect(ctx.popup.titleMissing).toBe(true);
		expect(ctx.sent).toHaveLength(0);
	});
});

it('sin sesión envía título, comentario, geometría y contacto recortado', () => {
	const ctx = open();
	return Promise.resolve().then(function () {
		ctx.popup.captchaAnswer = '7';
		return ctx.popup.solveCaptcha();
	}).then(function () {
		ctx.popup.title = '  Clausurado ';
		ctx.popup.description = 'Cerrado desde el año pasado.';
		ctx.popup.submission.name = ' Pedro ';
		ctx.popup.submission.email = 'pedro@ejemplo.org';
		return ctx.popup.send();
	}).then(function () {
		expect(ctx.sent).toEqual([{
			Type: 'MARKER',
			Title: 'Clausurado',
			Description: 'Cerrado desde el año pasado.',
			Geometry: { Lat: -34.5, Lon: -60.5 },
			Contact: { Name: 'Pedro', Email: 'pedro@ejemplo.org' },
			Anonymous: true
		}]);
		expect(ctx.popup.sent).toBe(true);
	});
});

it('con sesión envía con la cuenta y sin datos de contacto', () => {
	const ctx = open({ Logged: true });
	ctx.popup.title = 'Clausurado';
	ctx.popup.submission.name = 'ignorado';
	return ctx.popup.send().then(function () {
		expect(ctx.sent[0].Contact).toEqual({ Name: '', Email: '' });
		expect(ctx.sent[0].Anonymous).toBe(false);
	});
});

it('con sesión se puede enviar de forma anónima y volver a la cuenta', () => {
	const ctx = open({ Logged: true });
	ctx.popup.submission.SendAnonymously();
	expect(ctx.popup.submission.ContactFieldsVisible()).toBe(true);
	expect(ctx.popup.submission.CanReturnToAccount()).toBe(true);
	ctx.popup.submission.ReturnToAccount();
	expect(ctx.popup.submission.SendsAsAccount()).toBe(true);
});

it('si el servicio falla, informa el error y permite reintentar', () => {
	const ctx = open({ Logged: true, send() { return Promise.reject(new Error('503')); } });
	err.calls.length = 0;
	ctx.popup.title = 'Clausurado';
	return ctx.popup.send().then(function () {
		expect(ctx.popup.sent).toBe(false);
		expect(ctx.popup.sending).toBe(false);
		expect(err.calls).toHaveLength(1);
	});
});

describe('commentSend: textos');

it('nombra el tipo, la cartografía y a quien recibe', () => {
	const ctx = open({ Type: 'COMMENT' });
	expect(ctx.popup.kindName).toBe('Comentario');
	expect(ctx.popup.workName).toBe('Establecimientos educativos 2022');
	expect(ctx.popup.recipientName).toBe('Marta Gil');
	const anonymous = open({ AuthorName: '' });
	expect(anonymous.popup.recipientName).toBe('Quien administra la cartografía');
});

describe('commentSend: cierre');

it('al cerrarse se resuelve con false si no se envió', () => {
	const ctx = open({ Logged: true });
	ctx.popup.onHidden();
	return ctx.promise.then(function (sent) {
		expect(sent).toBe(false);
	});
});

it('al cerrarse se resuelve con true si se envió', () => {
	const ctx = open({ Logged: true });
	ctx.popup.title = 'Clausurado';
	return ctx.popup.send().then(function () {
		ctx.popup.onHidden();
		return ctx.promise;
	}).then(function (sent) {
		expect(sent).toBe(true);
	});
});

describe('commentSend: Enter en el título');

it('sin la verificación resuelta, Enter no envía', () => {
	const ctx = open();
	ctx.popup.title = 'Falta una calle';
	return ctx.popup.sendIfReady().then(function () {
		expect(ctx.sent).toHaveLength(0);
	});
});

it('con sesión y título, Enter envía igual que el botón', () => {
	const ctx = open({ Logged: true });
	ctx.popup.title = 'Falta una calle';
	return ctx.popup.sendIfReady().then(function () {
		expect(ctx.sent).toHaveLength(1);
		expect(ctx.sent[0].Title).toBe('Falta una calle');
	});
});
