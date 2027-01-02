// Posición de un renglón desplazable. Reciben lo que mide el navegador, para poder probarlas.
const TOLERANCE_PIXELS = 1;
// Lo que queda a la vista de la opción vecina, para que se note que hay más.
const PEEK_PIXELS = 36;

/** De qué lados quedaron opciones fuera de la vista. */
export function hiddenSides(rail) {
	return {
		before: rail.scrollLeft > TOLERANCE_PIXELS,
		after: rail.scrollLeft + rail.clientWidth < rail.scrollWidth - TOLERANCE_PIXELS
	};
}

/** El desplazamiento que deja a la vista la opción, sin moverlo si ya lo está. */
export function scrollToShow(rail, option) {
	const limit = Math.max(rail.scrollWidth - rail.clientWidth, 0);
	const right = option.left + option.width;
	if (right > rail.scrollLeft + rail.clientWidth) {
		return Math.min(right + PEEK_PIXELS - rail.clientWidth, limit);
	}
	if (option.left < rail.scrollLeft) {
		return Math.max(option.left - PEEK_PIXELS, 0);
	}
	return rail.scrollLeft;
}
