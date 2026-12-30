import { describe, it, expect } from './_harness.mjs';
import { createVideographyLoader } from '../classes/videographyLoader.js';

function fakeSources(script, voiceIndexVersion) {
	const calls = { script: 0, voice: 0 };
	const player = {
		cargarLocucion() {
			calls.voice++;
			return Promise.resolve('locución');
		}
	};
	const sources = {
		loadPlayer: () => Promise.resolve(player),
		getScript() {
			calls.script++;
			return Promise.resolve({ Script: script, VoiceIndexVersion: voiceIndexVersion });
		},
		voiceFolder: () => '/media/voice/'
	};
	return { calls: calls, load: createVideographyLoader(sources) };
}

const videography = { PlaceId: 10, Topic: 'salud', Hash: 'abc' };

describe('Videografías: carga anticipada');

it('lo pedido por adelantado no se vuelve a pedir al reproducir', async () => {
	const { calls, load } = fakeSources({ id: 1 }, 'v1');
	await load(videography);
	const loaded = await load(videography);
	expect(loaded.narration).toBe('locución');
	expect(calls).toEqual({ script: 1, voice: 1 });
});

it('sin voz grabada no pide la locución', async () => {
	const { calls, load } = fakeSources({ id: 1 }, null);
	await load(videography);
	expect(calls.voice).toBe(0);
});

it('conserva solo las últimas', async () => {
	const { calls, load } = fakeSources({ id: 1 }, null);
	for (let position = 0; position < 7; position++) {
		await load({ PlaceId: position, Topic: 'salud', Hash: 'abc' });
	}
	await load({ PlaceId: 0, Topic: 'salud', Hash: 'abc' });
	expect(calls.script).toBe(8);
});
