import { describe, it, expect } from './_harness.mjs';
import { generateCovers } from '../classes/coverGeneration.js';

function fakeSources(steps, staleIds) {
	const stored = [];
	const db = {
		GetPendingVideographyCovers: (after) => Promise.resolve(steps[after]),
		StoreVideographyCover(id, hash, image) {
			stored.push([id, hash, image]);
			return Promise.resolve({ Stored: !staleIds.includes(id) });
		}
	};
	const photographer = { take: (cover) => Promise.resolve('jpeg de ' + cover) };
	return { db: db, photographer: photographer, stored: stored };
}

const STEPS = {
	0: { Covers: [{ Id: 1, Hash: 'a', Cover: 'uno' }], AfterId: 2, Processed: 2, Done: false, Total: 3 },
	2: { Covers: [{ Id: 3, Hash: 'c', Cover: 'tres' }], AfterId: 3, Processed: 1, Done: true, Total: 3 }
};

describe('Videografías: generación de carátulas');

it('recorre los tramos y sube cada una de las que faltan', async () => {
	const { db, photographer, stored } = fakeSources(STEPS, []);
	const result = await generateCovers(db, photographer, () => null, () => false);
	expect(stored).toEqual([[1, 'a', 'jpeg de uno'], [3, 'c', 'jpeg de tres']]);
	expect(result).toEqual({ generated: 2, reviewed: 3, total: 3 });
});

it('no cuenta las que cambiaron mientras se dibujaban', async () => {
	const { db, photographer } = fakeSources(STEPS, [1]);
	const result = await generateCovers(db, photographer, () => null, () => false);
	expect(result.generated).toBe(1);
});

it('se detiene si se cerró la pantalla', async () => {
	const { db, photographer, stored } = fakeSources(STEPS, []);
	await generateCovers(db, photographer, () => null, () => true);
	expect(stored).toEqual([]);
});
