import { describe, it, expect } from './_harness.mjs';
import { createCoverBatcher } from '../classes/coverBatcher.js';

function fakeServer(available) {
	const requests = [];
	const load = createCoverBatcher((hashes) => {
		requests.push(hashes);
		const images = {};
		for (const hash of hashes) {
			if (available.includes(hash)) {
				images[hash] = 'imagen ' + hash;
			}
		}
		return Promise.resolve(images);
	}, 0);
	return { requests: requests, load: load };
}

describe('Videografías: carátulas en un solo pedido');

it('junta en un pedido las que se necesitan a la vez, ordenadas', async () => {
	const { requests, load } = fakeServer(['a', 'b']);
	const images = await Promise.all([load('b'), load('a'), load('b')]);
	expect(images).toEqual(['imagen b', 'imagen a', 'imagen b']);
	expect(requests).toEqual([['a', 'b']]);
});

it('no vuelve a pedir una ya recibida', async () => {
	const { requests, load } = fakeServer(['a']);
	await load('a');
	await load('a');
	expect(requests.length).toBe(1);
});

it('devuelve nulo si no está generada y la vuelve a pedir la próxima vez', async () => {
	const { requests, load } = fakeServer([]);
	expect(await load('a')).toBe(null);
	await load('a');
	expect(requests.length).toBe(2);
});

it('respeta el máximo de carátulas por pedido', async () => {
	const { requests, load } = fakeServer([]);
	const hashes = Array.from({ length: 41 }, (unused, position) => 'h' + position);
	await Promise.all(hashes.map(load));
	expect(requests.map((request) => request.length)).toEqual([40, 1]);
});
