import { describe, it, expect } from './_harness.mjs';
import { loadPlayer } from '../classes/videography.js';

// Cada archivo pedido consume un resultado de su lista: true si carga, false si falla.
function fakePage(results) {
	const requested = [];
	globalThis.window = { location: { origin: '' }, SintesisDePoblaciones: { configurar() {} } };
	globalThis.document = {
		createElement: (tag) => ({ tag, remove() {} }),
		head: {
			appendChild(element) {
				requested.push(element.tag);
				const loads = results[element.tag].shift();
				queueMicrotask(() => {
					if (loads) {
						element.onload();
					} else {
						element.onerror();
					}
				});
			}
		}
	};
	return requested;
}

describe('carga del reproductor de videografías', () => {
	it('si los archivos no cargan informa el error y permite volver a pedirlos', async () => {
		fakePage({ link: [false, false], script: [true] });
		let message = '';
		await loadPlayer().then(null, (error) => {
			message = error.message;
		});
		expect(message).toBe('No se pudo cargar el reproductor de videografías.');

		const requested = fakePage({ link: [false, true], script: [true] });
		const player = await loadPlayer();
		expect(player === window.SintesisDePoblaciones).toBe(true);
		expect(requested).toEqual(['link', 'script', 'link']);
	});
});
