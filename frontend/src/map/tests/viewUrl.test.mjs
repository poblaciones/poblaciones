import { describe, it, expect } from './_harness.mjs';
import ViewUrl from '@/map/classes/ViewUrl';

function target(pathname, search) {
	const calls = [];
	return {
		origin: 'https://mapa.example',
		pathname: pathname,
		search: search || '',
		assign(url) { calls.push('assign ' + url); },
		reload() { calls.push('reload'); },
		calls: calls
	};
}

describe('ViewUrl: título sugerido');

it('dentro de una cartografía, el título sugerido es «Vista en <título de la cartografía>»', () => {
	expect(ViewUrl.SuggestedTitle('Establecimientos educativos')).toBe('Vista en Establecimientos educativos');
});

it('fuera de una cartografía, sugiere un título genérico', () => {
	expect(ViewUrl.SuggestedTitle(null)).toBe('Vista del mapa');
	expect(ViewUrl.SuggestedTitle('')).toBe('Vista del mapa');
});

describe('ViewUrl: direcciones admitidas');

it('acepta rutas del sitio con fragmento', () => {
	expect(ViewUrl.IsSafe('/map/12/#/@-34.6,-58.4,12z/l=5!v0')).toBe(true);
	expect(ViewUrl.IsSafe('/#/@-34.6,-58.4,12z')).toBe(true);
});

it('rechaza otros dominios, esquemas, rutas relativas al protocolo y caracteres de control', () => {
	expect(ViewUrl.IsSafe('https://otro.example/map/')).toBe(false);
	expect(ViewUrl.IsSafe('//otro.example/map/')).toBe(false);
	expect(ViewUrl.IsSafe('/\\otro.example/')).toBe(false);
	expect(ViewUrl.IsSafe('javascript:alert(1)')).toBe(false);
	expect(ViewUrl.IsSafe('/map/12/\n#x')).toBe(false);
	expect(ViewUrl.IsSafe(null)).toBe(false);
	expect(ViewUrl.IsSafe('')).toBe(false);
});

it('la dirección absoluta suma el dominio actual y no acepta una insegura', () => {
	expect(ViewUrl.Absolute('/map/12/#/@1,2,3z', 'https://mapa.example')).toBe('https://mapa.example/map/12/#/@1,2,3z');
	let message = '';
	try {
		ViewUrl.Absolute('//otro.example/', 'https://mapa.example');
	} catch (e) {
		message = e.message;
	}
	expect(message).toBe('La dirección de la vista no es válida.');
});

describe('ViewUrl: restituir y abrir');

function history() {
	const pushed = [];
	return { pushed: pushed, pushState(state, title, url) { pushed.push([state, title, url]); } };
}

it('restituir apunta el historial a la dirección completa y recarga, sin cambiar el fragmento por asignación', () => {
	const location = target('/map/12/');
	const h = history();
	ViewUrl.Restore('/map/12/#/@-34.6,-58.4,12z/l=8601!v3!a2!i3!w0,0,0,0,0', location, h);
	expect(h.pushed).toEqual([[{ route: '/@-34.6,-58.4,12z/l=8601!v3!a2!i3!w0,0,0,0,0' }, '', '/map/12/#/@-34.6,-58.4,12z/l=8601!v3!a2!i3!w0,0,0,0,0']]);
	expect(location.calls).toEqual(['reload']);
});

it('restituir en otra ruta también usa el historial y recarga', () => {
	const location = target('/map/5/');
	const h = history();
	ViewUrl.Restore('/map/12/#/@-34.6,-58.4,12z', location, h);
	expect(h.pushed[0][2]).toBe('/map/12/#/@-34.6,-58.4,12z');
	expect(location.calls).toEqual(['reload']);
});

it('la parte de la ruta es lo que sigue al numeral, o vacía si no hay', () => {
	expect(ViewUrl.RouteOf('/map/1/#/@1,2,3z/l=5')).toBe('/@1,2,3z/l=5');
	expect(ViewUrl.RouteOf('/map/1/')).toBe('');
});

it('una dirección insegura no navega', () => {
	const location = target('/map/12/');
	const h = history();
	let failed = false;
	try {
		ViewUrl.Restore('https://otro.example/', location, h);
	} catch (e) {
		failed = true;
	}
	expect(failed).toBe(true);
	expect(location.calls).toEqual([]);
	expect(h.pushed).toEqual([]);
});

it('abrir usa una pestaña nueva, sin vínculo con la actual, y no toca la ubicación', () => {
	const location = target('/map/12/');
	const opened = [];
	ViewUrl.OpenInNewTab('/map/3/#/@1,2,3z', location, { open(url, name, features) { opened.push([url, name, features]); } });
	expect(opened).toEqual([['https://mapa.example/map/3/#/@1,2,3z', '_blank', 'noopener']]);
	expect(location.calls).toEqual([]);
});
