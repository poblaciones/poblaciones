// Interpreta un arrastre con el dedo: primero decide el eje y, al soltar, si alcanza para pasar. Sin dependencias, para poder probarlo.
const AXIS_PIXELS = 8;
const PASS_PIXELS = 60;
const FLICK_PIXELS = 24;
const FLICK_PIXELS_PER_MILLISECOND = 0.4;
// En los extremos del recorrido el arrastre cede menos que el dedo.
const EDGE_RESISTANCE = 0.3;

export function createSwipe(x, y, time) {
	return { startX: x, startY: y, startTime: time, axis: null, x: 0, y: 0 };
}

export function dragSwipe(swipe, x, y) {
	swipe.x = x - swipe.startX;
	swipe.y = y - swipe.startY;
	if (swipe.axis === null && Math.max(Math.abs(swipe.x), Math.abs(swipe.y)) >= AXIS_PIXELS) {
		if (Math.abs(swipe.x) > Math.abs(swipe.y)) {
			swipe.axis = 'x';
		} else {
			swipe.axis = 'y';
		}
	}
}

/** Cuánto se mueve la pieza con el dedo. Hacia la izquierda sale a su página; hacia la derecha no hay nada. */
export function offsetOfSwipe(swipe, isFirst, isLast) {
	if (swipe.axis === 'x') {
		return { x: Math.min(swipe.x, 0), y: 0 };
	}
	if (swipe.axis === 'y') {
		const isAtEdge = (isFirst && swipe.y > 0) || (isLast && swipe.y < 0);
		if (isAtEdge) {
			return { x: 0, y: swipe.y * EDGE_RESISTANCE };
		}
		return { x: 0, y: swipe.y };
	}
	return { x: 0, y: 0 };
}

/** «next», «previous», «leave» o null. Un movimiento corto también pasa, si es rápido. */
export function resultOfSwipe(swipe, time) {
	let distance = 0;
	if (swipe.axis !== null) {
		distance = swipe[swipe.axis];
	}
	const length = Math.abs(distance);
	const speed = length / Math.max(time - swipe.startTime, 1);
	const passes = length >= PASS_PIXELS || (length >= FLICK_PIXELS && speed >= FLICK_PIXELS_PER_MILLISECOND);
	if (!passes) {
		return null;
	}
	if (swipe.axis === 'x') {
		if (distance < 0) {
			return 'leave';
		}
		return null;
	}
	if (distance < 0) {
		return 'next';
	}
	return 'previous';
}
