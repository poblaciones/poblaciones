// Mismo corte que los estilos de pantallas angostas de site.css.
const NARROW = '(max-width: 860px)';

export function isNarrowScreen() {
	return window.matchMedia(NARROW).matches;
}
