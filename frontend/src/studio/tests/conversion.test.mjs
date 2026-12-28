import { describe, it, expect } from './_harness.mjs';
import { canSkipConversion, profileFor, targetSize } from '../classes/conversion.js';

describe('Conversión');

it('los verticales se convierten siempre a 720p', () => {
	expect(profileFor('1080p', true)).toBe('720p');
	expect(profileFor('1080p', false)).toBe('1080p');
	expect(profileFor(undefined, false)).toBe('720p');
});

it('reduce el lado menor sin ampliar', () => {
	expect(targetSize(1080, 1920, 720)).toEqual({ width: 720, height: 1280 });
	expect(targetSize(1920, 1080, 720)).toEqual({ width: 1280, height: 720 });
	expect(targetSize(640, 360, 720)).toEqual({ width: 640, height: 360 });
});

it('no convierte un MP4 H.264 que ya es liviano', () => {
	const source = { isMp4: true, codec: 'avc', width: 720, height: 1280, durationSeconds: 60, bytes: 3000000 };
	expect(canSkipConversion(source, '720p')).toBe(true);
	expect(canSkipConversion(Object.assign({}, source, { bytes: 20000000 }), '720p')).toBe(false);
	expect(canSkipConversion(Object.assign({}, source, { codec: 'hevc' }), '720p')).toBe(false);
});
