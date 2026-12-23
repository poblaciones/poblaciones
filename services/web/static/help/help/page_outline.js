/**
 * «En esta página» (`[data-ay-page-outline]`): las secciones del artículo que se está leyendo.
 */
export class PageOutline {
	#nav;

	constructor(nav) {
		this.#nav = nav;
	}

	Show(article) {
		this.#nav.replaceChildren();
		const list = article.querySelector('.ay-ayuda-pagina-movil ol');
		if (list !== null) {
			const title = this.#nav.ownerDocument.createElement('p');
			title.className = 'ay-ayuda-pagina__titulo';
			title.textContent = 'En esta página';
			this.#nav.append(title, list.cloneNode(true));
		}
	}

	Mark(sectionId) {
		for (const link of this.#nav.querySelectorAll('[data-ay-outline-link]')) {
			link.setAttribute('aria-current', String(link.dataset.ayOutlineLink == sectionId));
		}
	}
}

/**
 * El índice de temas (`[data-ay-help-topics]`): en pantallas angostas es un desplegable cerrado; en las anchas se
 * muestra abierto y con el artículo actual a la vista.
 */
export class TopicsDisclosure {
	constructor(details) {
		const window = details.ownerDocument.defaultView;
		if (typeof window.matchMedia != 'function' || window.matchMedia('(min-width: 992px)').matches == false) {
			return;
		}
		details.open = true;
		const tree = details.closest('.ay-ayuda-temas__arbol');
		const current = details.querySelector('[aria-current="page"]');
		if (tree !== null && current !== null) {
			const offset = current.getBoundingClientRect().top - tree.getBoundingClientRect().top;
			if (offset > tree.clientHeight) {
				tree.scrollTop = offset - tree.clientHeight / 2;
			}
		}
	}
}
