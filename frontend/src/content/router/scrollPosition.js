import site from '../classes/site';

export function scrollPosition(to, from, savedPosition) {
	// Abrir o cerrar la ventana de video no mueve la página.
	if (to.path === from.path || site.keepScroll) {
		return false;
	}
	if (savedPosition) {
		// La página tiene que volver a dibujarse antes de poder desplazarse.
		return new Promise((resolve) => setTimeout(() => resolve(savedPosition), 50));
	}
	return { x: 0, y: 0 };
}
