import { describe, it, expect } from './_harness.mjs';
import { releasePlayback, takePlayback, watchMediaElements } from '../classes/playback.js';
import { createSwipe, dragSwipe, offsetOfSwipe, resultOfSwipe } from '../classes/swipe.js';
import { isLiked, rememberLike, visitorId } from '../classes/likes.js';
import { hiddenSides, scrollToShow } from '../classes/strip.js';
import { isForPhones } from '../classes/siteLinks.js';

function swipeOf(x, y, milliseconds) {
	const swipe = createSwipe(100, 400, 0);
	dragSwipe(swipe, 100 + x, 400 + y);
	return resultOfSwipe(swipe, milliseconds);
}

function makeStorage() {
	const values = {};
	return {
		getItem(key) {
			if (key in values) {
				return values[key];
			}
			return null;
		},
		setItem(key, value) {
			values[key] = value;
		}
	};
}

describe('Reels');

it('al empezar una reproducción se detiene la anterior, y solo esa', () => {
	const stopped = [];
	takePlayback('a', () => stopped.push('a'));
	takePlayback('a', () => stopped.push('a'));
	takePlayback('b', () => stopped.push('b'));
	expect(stopped).toEqual(['a']);
	releasePlayback('b');
	takePlayback('c', () => stopped.push('c'));
	expect(stopped).toEqual(['a']);
	releasePlayback('c');
});

it('un elemento de video cualquiera también detiene al que estaba en marcha', () => {
	let listener = null;
	watchMediaElements({ addEventListener(name, callback) { listener = callback; } });
	const paused = [];
	takePlayback('videografía', () => paused.push('videografía'));
	const media = { pause() { paused.push('video'); } };
	listener({ target: media });
	expect(paused).toEqual(['videografía']);
	releasePlayback(media);
});

it('el arrastre vertical pasa de pieza y el horizontal hacia la izquierda va a su página', () => {
	expect(swipeOf(0, -120, 500)).toBe('next');
	expect(swipeOf(0, 120, 500)).toBe('previous');
	expect(swipeOf(-120, 10, 500)).toBe('leave');
	expect(swipeOf(120, 10, 500)).toBe(null);
});

it('un movimiento corto solo cuenta si es rápido', () => {
	expect(swipeOf(0, -30, 50)).toBe('next');
	expect(swipeOf(0, -30, 400)).toBe(null);
	expect(swipeOf(0, -4, 5)).toBe(null);
});

it('en los extremos del recorrido el arrastre cede menos', () => {
	const swipe = createSwipe(0, 0, 0);
	dragSwipe(swipe, 0, 100);
	expect(offsetOfSwipe(swipe, true, false).y).toBe(30);
	expect(offsetOfSwipe(swipe, false, false).y).toBe(100);
});

it('los «me gusta» se recuerdan y se quitan, con un mismo identificador de navegador', () => {
	const storage = makeStorage();
	rememberLike(storage, 'video/3', true);
	rememberLike(storage, 'video/4', true);
	rememberLike(storage, 'video/3', false);
	expect(isLiked(storage, 'video/3')).toBe(false);
	expect(isLiked(storage, 'video/4')).toBe(true);
	expect(visitorId(storage)).toBe(visitorId(storage));
	expect(visitorId(storage).length).toBe(32);
});

it('el renglón desplazable indica de qué lado hay más y trae la opción elegida', () => {
	const rail = { scrollLeft: 100, clientWidth: 200, scrollWidth: 600 };
	expect(hiddenSides(rail)).toEqual({ before: true, after: true });
	expect(hiddenSides({ scrollLeft: 400, clientWidth: 200, scrollWidth: 600 })).toEqual({ before: true, after: false });
	expect(scrollToShow(rail, { left: 150, width: 50 })).toBe(100);
	expect(scrollToShow(rail, { left: 560, width: 40 })).toBe(400);
	expect(scrollToShow(rail, { left: 20, width: 40 })).toBe(0);
});

it('el historial de cambios del software no se ofrece en teléfonos', () => {
	expect(isForPhones({ Url: 'https://example.org/blob/master/CHANGELOG.md' })).toBe(false);
	expect(isForPhones({ Url: '/terminos' })).toBe(true);
});
