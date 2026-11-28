import { describe, it, expect } from './_harness.mjs';
import CommentSubmission from '@/map/classes/CommentSubmission';

describe('CommentSubmission: verificación');

it('sin sesión y sin verificación previa, pide el captcha y no deja enviar', () => {
	const sub = new CommentSubmission(false, false);
	expect(sub.RequiresCaptcha()).toBe(true);
	expect(sub.CanSend()).toBe(false);
});

it('resuelto el captcha, no se vuelve a pedir en la sesión', () => {
	const sub = new CommentSubmission(false, false);
	sub.SolveCaptcha();
	expect(sub.RequiresCaptcha()).toBe(false);
	expect(sub.CanSend()).toBe(true);
	expect(new CommentSubmission(false, true).RequiresCaptcha()).toBe(false);
});

it('con sesión iniciada nunca se pide', () => {
	const sub = new CommentSubmission(true, false);
	expect(sub.RequiresCaptcha()).toBe(false);
	expect(sub.CanSend()).toBe(true);
});

describe('CommentSubmission: autoría');

it('con sesión se envía con la cuenta y no se muestran los campos de contacto', () => {
	const sub = new CommentSubmission(true, false);
	expect(sub.SendsAsAccount()).toBe(true);
	expect(sub.ContactFieldsVisible()).toBe(false);
});

it('con sesión, la X envía de forma anónima y el enlace vuelve a la cuenta', () => {
	const sub = new CommentSubmission(true, false);
	sub.SendAnonymously();
	expect(sub.SendsAsAccount()).toBe(false);
	expect(sub.ContactFieldsVisible()).toBe(true);
	expect(sub.CanReturnToAccount()).toBe(true);
	sub.ReturnToAccount();
	expect(sub.SendsAsAccount()).toBe(true);
	expect(sub.CanReturnToAccount()).toBe(false);
});

it('sin sesión se muestran los campos de contacto y no hay cuenta a la cual volver', () => {
	const sub = new CommentSubmission(false, true);
	expect(sub.ContactFieldsVisible()).toBe(true);
	expect(sub.CanReturnToAccount()).toBe(false);
});

it('los datos de contacto se recortan y se omiten al enviar con la cuenta', () => {
	const sub = new CommentSubmission(false, true);
	sub.name = '  Lucía  ';
	sub.email = ' lucia@ejemplo.org ';
	expect(sub.Contact()).toEqual({ Name: 'Lucía', Email: 'lucia@ejemplo.org' });
	const account = new CommentSubmission(true, false);
	account.name = 'Lucía';
	expect(account.Contact()).toEqual({ Name: '', Email: '' });
});
