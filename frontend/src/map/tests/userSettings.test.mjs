import { describe, it, expect } from './_harness.mjs';
import userSettings, { axiosDouble } from './_stubs/userSettings.mjs';

const URL = '/services/user/SetSetting';

function newUser(settings) {
	global.window = global.window || {};
	window.host = 'http://srv';
	axiosDouble.reset();
	return { Settings: settings };
}

describe('userSettings: lectura');

it('devuelve el valor guardado o el predeterminado', () => {
	const user = newUser({ ultima: 7 });
	expect(userSettings.Get(user, 'ultima', null)).toBe(7);
	expect(userSettings.Get(user, 'otra', 'x')).toBe('x');
});

describe('userSettings: escritura');

it('actualiza el valor local y lo envía al servidor como JSON', async () => {
	const user = newUser({});
	await userSettings.Set(user, URL, 'ultima', 7);
	expect(user.Settings.ultima).toBe(7);
	expect(axiosDouble.posts).toHaveLength(1);
	expect(axiosDouble.posts[0].url).toBe('http://srv/services/user/SetSetting');
	expect(axiosDouble.posts[0].args).toEqual({ k: 'ultima', v: '7' });
});

it('si el valor no cambia no envía nada', () => {
	const user = newUser({ ultima: 7 });
	expect(userSettings.Set(user, URL, 'ultima', 7) === undefined).toBe(true);
	expect(axiosDouble.posts).toHaveLength(0);
});

it('si el servidor falla vuelve al valor anterior y propaga el error', async () => {
	const user = newUser({ ultima: 7 });
	axiosDouble.failNext = true;
	let failed = false;
	await userSettings.Set(user, URL, 'ultima', 9).catch(function () { failed = true; });
	expect(failed).toBe(true);
	expect(user.Settings.ultima).toBe(7);
});
