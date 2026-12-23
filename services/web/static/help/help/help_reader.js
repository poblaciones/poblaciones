import { PageOutline } from './page_outline.js';

const WIDE_SCREEN = '(min-width: 1200px)';
const LOAD_MARGIN_IN_SCREENS = 1.5;
const ACTIVE_LINE_RATIO = 1 / 3;
const PINNED_TOLERANCE = 2;
const READ_DELAY_MS = 3000;
const UPWARD_KEYS = ['ArrowUp', 'PageUp', 'Home'];

/**
 * La lectura de los artículos (`[data-ay-reader]`, con la dirección que registra lecturas). Mantiene la ruta fija, el
 * árbol de temas, «En esta página» y la valoración según el artículo que se está leyendo. Con
 * `data-ay-reader-continuous`, además suma el artículo anterior y el siguiente a medida que se llega a los bordes.
 */
export class HelpReader {
	#window;
	#document;
	#root;
	#column;
	#bar;
	#tree;
	#slot;
	#outline;
	#http;
	#startArticle;
	#wide;
	#continuous;
	#active = null;
	#pinned = null;
	#placedSurvey = null;
	#readPaths = new Set();
	#readTimer = null;
	#fragments = new Map();
	#busy = { previous: false, next: false };
	#lastScroll = 0;
	#wantsPrevious = false;
	#touchStart = 0;
	#scheduled = false;

	constructor(root, services, startArticle) {
		this.#root = root;
		this.#document = root.ownerDocument;
		this.#window = this.#document.defaultView;
		this.#http = services.http;
		this.#startArticle = startArticle;
		this.#column = root.querySelector('[data-ay-reader-column]');
		this.#bar = root.querySelector('[data-ay-reader-bar]');
		this.#tree = root.querySelector('.ay-ayuda-temas__arbol');
		this.#slot = root.querySelector('[data-ay-survey-slot]');
		this.#outline = new PageOutline(root.querySelector('[data-ay-page-outline]'));
		this.#wide = this.#window.matchMedia(WIDE_SCREEN);
		this.#continuous = root.hasAttribute('data-ay-reader-continuous');

		const first = this.#Articles()[0];
		this.#readPaths.add(first.dataset.path);
		root.classList.add('ay-lector');
		this.#bar.hidden = false;
		if (this.#continuous) {
			this.#PrepareContinuous(first);
		}
		this.#Pin(first);
		this.#Activate(first);
		this.#Listen();
		this.#Schedule();
	}

	#PrepareContinuous(first) {
		this.#RemoveNeighborLinks(first);
		// El anclaje del navegador movería la página al insertar artículos y encadenaría cargas sin fin.
		this.#document.documentElement.style.overflowAnchor = 'none';
		this.#window.history.scrollRestoration = 'manual';
		this.#lastScroll = this.#window.scrollY;
		this.#Prefetch(first.dataset.previous);
		this.#Prefetch(first.dataset.next);
	}

	#Listen() {
		this.#window.addEventListener('scroll', () => this.#Schedule(), { passive: true });
		this.#window.addEventListener('resize', () => this.#Schedule());
		this.#wide.addEventListener('change', () => {
			this.#ReturnSurvey();
			this.#PlaceSurvey();
		});
		this.#root.addEventListener('click', (event) => this.#Click(event));
		// Con la página ya en el tope no hay desplazamiento que avise que se quiere seguir subiendo.
		this.#window.addEventListener('wheel', (event) => {
			if (event.deltaY < 0) {
				this.#AskPrevious();
			}
		}, { passive: true });
		this.#window.addEventListener('keydown', (event) => {
			if (UPWARD_KEYS.includes(event.key)) {
				this.#AskPrevious();
			}
		});
		this.#window.addEventListener('touchstart', (event) => {
			this.#touchStart = event.touches[0].clientY;
		}, { passive: true });
		this.#window.addEventListener('touchmove', (event) => {
			if (event.touches[0].clientY > this.#touchStart) {
				this.#AskPrevious();
			}
		}, { passive: true });
	}

	#AskPrevious() {
		this.#wantsPrevious = true;
		this.#Schedule();
	}

	#Schedule() {
		if (this.#scheduled == false) {
			this.#scheduled = true;
			this.#window.requestAnimationFrame(() => {
				this.#scheduled = false;
				this.#Refresh();
			});
		}
	}

	#Refresh() {
		if (this.#window.scrollY < this.#lastScroll) {
			this.#wantsPrevious = true;
		}
		this.#lastScroll = this.#window.scrollY;
		this.#Activate(this.#ArticleBeingRead());
		this.#MarkSection();
		if (this.#continuous) {
			this.#LoadNearEdges();
		}
	}

	#Articles() {
		return Array.from(this.#column.querySelectorAll('[data-ay-article]'));
	}

	/** Un título se considera alcanzado cuando supera el primer tercio de la zona de lectura. */
	#ActiveLine() {
		const bar = this.#bar.offsetHeight;
		return bar + (this.#window.innerHeight - bar) * ACTIVE_LINE_RATIO;
	}

	/** El artículo al que se fue a propósito se mantiene activo, aunque el siguiente ya asome, hasta que se desplace. */
	#Pin(article) {
		this.#pinned = { article: article, position: this.#window.scrollY };
	}

	#ArticleBeingRead() {
		if (this.#pinned !== null) {
			if (Math.abs(this.#window.scrollY - this.#pinned.position) <= PINNED_TOLERANCE) {
				return this.#pinned.article;
			}
			this.#pinned = null;
		}
		const articles = this.#Articles();
		const line = this.#ActiveLine();
		let current = articles[0];
		for (const article of articles) {
			if (article.querySelector('h1').getBoundingClientRect().top <= line) {
				current = article;
			}
		}
		if (this.#IsAtTheEnd()) {
			current = articles[articles.length - 1];
		}
		return current;
	}

	/** Un último artículo o sección cortos nunca llegan hasta arriba: al final de todo, son los que se leen. */
	#IsAtTheEnd() {
		const articles = this.#Articles();
		const height = this.#document.documentElement.scrollHeight;
		const atBottom = this.#window.scrollY > 0 && this.#window.innerHeight + this.#window.scrollY >= height - 2;
		return atBottom && (this.#continuous == false || articles[articles.length - 1].dataset.next == '');
	}

	#Activate(article) {
		if (article === this.#active) {
			return;
		}
		const isFirstActivation = this.#active === null;
		this.#ReturnSurvey();
		this.#active = article;
		this.#bar.replaceChildren(article.querySelector('.ay-ruta ol').cloneNode(true));
		this.#outline.Show(article);
		this.#PlaceSurvey();
		this.#MarkTree();
		if (isFirstActivation == false) {
			this.#window.history.replaceState(null, '', article.dataset.url);
			this.#document.title = article.dataset.title;
			this.#ScheduleRead(article.dataset.path);
		}
	}

	#MarkSection() {
		const headings = this.#active.querySelectorAll('[data-ay-help-body] h2[id]');
		if (headings.length == 0) {
			return;
		}
		const line = this.#ActiveLine();
		let current = headings[0];
		for (const heading of headings) {
			if (heading.getBoundingClientRect().top <= line) {
				current = heading;
			}
		}
		if (this.#IsAtTheEnd()) {
			current = headings[headings.length - 1];
		}
		this.#outline.Mark(current.id);
	}

	/** Solo cuenta como lectura el artículo en el que se detiene: los que pasan al desplazarse, no. */
	#ScheduleRead(path) {
		this.#window.clearTimeout(this.#readTimer);
		if (this.#readPaths.has(path) == false) {
			this.#readTimer = this.#window.setTimeout(() => {
				this.#readPaths.add(path);
				this.#http.PostForm(this.#root.dataset.ayReader, { path: path });
			}, READ_DELAY_MS);
		}
	}

	#MarkTree() {
		let current = null;
		for (const link of this.#tree.querySelectorAll('a')) {
			if (link.getAttribute('href') == this.#active.dataset.url) {
				link.setAttribute('aria-current', 'page');
				current = link;
			} else {
				link.removeAttribute('aria-current');
			}
		}
		if (current === null) {
			return;
		}
		current.closest('.ay-ayuda-modulo').open = true;
		const area = this.#tree.getBoundingClientRect();
		const position = current.getBoundingClientRect();
		if (position.top < area.top || position.bottom > area.bottom) {
			this.#tree.scrollTop += position.top - area.top - this.#tree.clientHeight / 2;
		}
	}

	/** En pantallas anchas la valoración del artículo que se lee pasa a la columna derecha. */
	#PlaceSurvey() {
		const survey = this.#active.querySelector('[data-ay-help-survey]');
		if (this.#wide.matches && survey !== null) {
			this.#placedSurvey = { survey: survey, home: survey.parentElement };
			this.#slot.append(survey);
		}
	}

	#ReturnSurvey() {
		if (this.#placedSurvey !== null) {
			this.#placedSurvey.home.append(this.#placedSurvey.survey);
			this.#placedSurvey = null;
		}
	}

	#LoadNearEdges() {
		const articles = this.#Articles();
		const first = articles[0];
		const last = articles[articles.length - 1];
		const margin = this.#window.innerHeight * LOAD_MARGIN_IN_SCREENS;
		if (last.dataset.next != '' && last.getBoundingClientRect().bottom < this.#window.innerHeight + margin) {
			this.#Extend('next', last.dataset.next);
		}
		if (this.#wantsPrevious && first.dataset.previous != '' && first.getBoundingClientRect().top > -margin) {
			this.#Extend('previous', first.dataset.previous);
		}
		this.#wantsPrevious = false;
	}

	/** Si la carga falla, ese borde queda ocupado: se informa y no se reintenta en cada desplazamiento. */
	#Extend(side, url) {
		if (this.#busy[side]) {
			return;
		}
		this.#busy[side] = true;
		this.#Prefetch(url).then((html) => {
			const article = this.#Insert(side, html);
			this.#busy[side] = false;
			this.#Prefetch(article.dataset[side]);
			this.#Schedule();
		}).catch((error) => {
			this.#ShowFailure(side, url);
			throw error;
		});
	}

	#Prefetch(url) {
		if (url == '') {
			return null;
		}
		if (this.#fragments.has(url) == false) {
			this.#fragments.set(url, this.#http.GetText(url + '?fragment'));
		}
		return this.#fragments.get(url);
	}

	#Insert(side, html) {
		const template = this.#document.createElement('template');
		template.innerHTML = html;
		const article = template.content.querySelector('[data-ay-article]');
		this.#RemoveNeighborLinks(article);
		if (side == 'next') {
			this.#column.append(article);
		} else {
			// Lo que se está viendo no debe moverse al crecer la página por arriba.
			// El título y no el artículo: al dejar de ser el primero, este suma espacio arriba de él.
			const reference = this.#Articles()[0].querySelector('h1');
			const before = reference.getBoundingClientRect().top;
			this.#Articles()[0].before(article);
			this.#window.scrollBy({ top: reference.getBoundingClientRect().top - before, behavior: 'instant' });
			this.#lastScroll = this.#window.scrollY;
			if (this.#pinned !== null) {
				this.#pinned.position = this.#window.scrollY;
			}
		}
		this.#startArticle(article);
		return article;
	}

	#RemoveNeighborLinks(article) {
		const links = article.querySelector('.ay-ayuda-vecinos');
		if (links !== null) {
			links.remove();
		}
	}

	#ShowFailure(side, url) {
		const notice = this.#document.createElement('p');
		notice.className = 'ay-aviso';
		const link = this.#document.createElement('a');
		link.href = url;
		link.textContent = 'Abrirlo en su página.';
		notice.append('No se pudo cargar el artículo contiguo. ', link);
		if (side == 'next') {
			this.#column.append(notice);
		} else {
			this.#bar.after(notice);
		}
	}

	#Click(event) {
		const link = event.target.closest('a');
		const modified = event.ctrlKey || event.metaKey || event.shiftKey || event.altKey;
		if (link === null || event.button != 0 || modified) {
			return;
		}
		if (link.getAttribute('href').startsWith('#')) {
			this.#GoToSection(event, link);
		} else if (this.#tree.contains(link)) {
			this.#GoToLoadedArticle(event, link);
		}
	}

	/** Las anclas se repiten entre artículos: se buscan dentro del que corresponde. */
	#GoToSection(event, link) {
		let article = link.closest('[data-ay-article]');
		if (article === null) {
			article = this.#active;
		}
		const id = link.getAttribute('href').substring(1);
		const heading = article.querySelector('#' + this.#window.CSS.escape(id));
		if (heading !== null) {
			event.preventDefault();
			heading.scrollIntoView();
			this.#window.history.replaceState(null, '', article.dataset.url + '#' + id);
		}
	}

	#GoToLoadedArticle(event, link) {
		for (const article of this.#Articles()) {
			if (article.dataset.url == link.getAttribute('href')) {
				event.preventDefault();
				article.scrollIntoView({ behavior: 'instant' });
				this.#Pin(article);
				this.#Schedule();
			}
		}
	}
}
