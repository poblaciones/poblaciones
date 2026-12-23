import { Dom } from '../core/dom.js';

const WORD_SEPARATOR = /[^a-z0-9]+/;
const MAX_RESULTS = 8;
const SNIPPET_LENGTH = 150;

/**
 * Un texto preparado para comparar sin tildes ni mayúsculas, que conserva la posición de cada letra del original para
 * poder resaltar lo encontrado.
 */
export class FoldedText {
	constructor(original) {
		this.original = original;
		this.folded = '';
		this.map = [];
		for (let i = 0; i < original.length; i++) {
			const folded = FoldedText.Fold(original[i]);
			for (let j = 0; j < folded.length; j++) {
				this.folded += folded[j];
				this.map.push(i);
			}
		}
	}

	static Fold(text) {
		return text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
	}

	/** Como en el selector de indicadores del mapa: «tan» coincide con «Tandil» y no con «Catamarca». */
	Contains(token) {
		return this.#FindWordStart(token, 0) >= 0;
	}

	#FindWordStart(token, from) {
		let position = this.folded.indexOf(token, from);
		while (position > 0 && WORD_SEPARATOR.test(this.folded[position - 1]) == false) {
			position = this.folded.indexOf(token, position + 1);
		}
		return position;
	}

	/**
	 * Los tramos del original que coinciden con alguna palabra, en orden y sin superponerse.
	 */
	Matches(tokens) {
		const ranges = [];
		for (const token of tokens) {
			let position = this.#FindWordStart(token, 0);
			while (position >= 0) {
				ranges.push([this.map[position], this.map[position + token.length - 1] + 1]);
				position = this.#FindWordStart(token, position + token.length);
			}
		}
		ranges.sort((a, b) => a[0] - b[0]);
		const merged = [];
		for (const range of ranges) {
			const last = merged[merged.length - 1];
			if (last !== undefined && range[0] <= last[1]) {
				last[1] = Math.max(last[1], range[1]);
			} else {
				merged.push(range.slice());
			}
		}
		return merged;
	}

	/**
	 * El fragmento del original con la frase buscada o, si no está entera, el que reúne más palabras de la consulta.
	 */
	Excerpt(tokens, phrase, maxLength) {
		let positions = this.Matches(tokens).map((range) => range[0]);
		const whole = this.#FindWordStart(phrase, 0);
		if (whole >= 0) {
			positions = [this.map[whole]];
		}
		let start = 0;
		let found = 0;
		if (this.original.length > maxLength) {
			for (const position of positions) {
				const candidate = this.#WordStart(position);
				const count = this.#MatchWeight(tokens, candidate, candidate + maxLength);
				if (count > found) {
					found = count;
					start = candidate;
				}
			}
		}
		const end = Math.min(this.original.length, start + maxLength);
		const ranges = this.Matches(tokens).filter((range) => range[0] >= start && range[1] <= end);
		return { start: start, end: end, ranges: ranges };
	}

	/** Deja contexto antes de la posición, sin empezar en la mitad de una palabra. */
	#WordStart(position) {
		const start = Math.max(0, position - 40);
		if (start == 0) {
			return 0;
		}
		const space = this.original.indexOf(' ', start);
		if (space < 0 || space >= position) {
			return start;
		}
		return space + 1;
	}

	#MatchWeight(tokens, start, end) {
		return new FoldedText(this.original.substring(start, end)).Weight(tokens);
	}

	/** Cuánto de la consulta reúne el texto. Pesa el largo de cada palabra, para que «de» no iguale a «radios». */
	Weight(tokens) {
		let weight = 0;
		for (const token of tokens) {
			if (this.Contains(token)) {
				weight += token.length;
			}
		}
		return weight;
	}
}

/**
 * La búsqueda sobre los datos de la ayuda (`HelpSearchIndex` del servidor). Pondera el título, las palabras clave, los
 * subtítulos, el resumen y el texto; todas las palabras de la consulta deben aparecer. Cuando la coincidencia está en una
 * sección, el resultado lleva a ella.
 */
export class HelpSearchIndex {
	#entries;

	constructor(entries) {
		this.#entries = entries.map((entry) => ({
			url: entry.url,
			route: entry.route,
			draft: entry.draft,
			title: new FoldedText(entry.title),
			summary: new FoldedText(entry.summary),
			keywords: new FoldedText(entry.keywords),
			sections: entry.sections.map((section) => ({ id: section.id, title: new FoldedText(section.title), text: new FoldedText(section.text) })),
		}));
	}

	static Tokens(text) {
		return FoldedText.Fold(text).split(WORD_SEPARATOR).filter((token) => token != '');
	}

	Query(text) {
		const tokens = HelpSearchIndex.Tokens(text);
		if (tokens.length == 0) {
			return [];
		}
		const phrase = FoldedText.Fold(text.trim());
		const results = [];
		for (const entry of this.#entries) {
			const result = this.#Score(entry, tokens, phrase);
			if (result !== null) {
				results.push(result);
			}
		}
		results.sort((a, b) => b.score - a.score);
		return results.slice(0, MAX_RESULTS);
	}

	#Score(entry, tokens, phrase) {
		let score = 0;
		for (const token of tokens) {
			const found = this.#TokenScore(entry, token);
			if (found == 0) {
				return null;
			}
			score += found;
		}
		const match = this.#BestMatch(entry, tokens, phrase);
		let title = entry.title;
		let route = entry.route;
		let url = entry.url;
		const titleIsEnough = tokens.every((token) => entry.title.Contains(token));
		if (match.section !== null && match.section.id != '' && titleIsEnough == false) {
			title = match.section.title;
			url = entry.url + '#' + match.section.id;
			route = HelpSearchIndex.#Join(entry.route, entry.title.original);
		}
		return {
			score: score, url: url, route: route, draft: entry.draft,
			title: title, titleParts: title.Excerpt(tokens, phrase, 200),
			excerpt: match.text, excerptParts: match.text.Excerpt(tokens, phrase, SNIPPET_LENGTH),
		};
	}

	/**
	 * El texto que explica por qué el artículo apareció: el que más palabras de la consulta contiene entre las secciones
	 * y el resumen. Si las palabras están solo en un subtítulo o en las palabras clave, se muestra eso.
	 */
	#BestMatch(entry, tokens, phrase) {
		const candidates = entry.sections.map((section) => ({ section: section, text: section.text }));
		candidates.push({ section: null, text: entry.summary });
		let best = null;
		let bestWeight = 0;
		for (const candidate of candidates) {
			let weight = candidate.text.Weight(tokens);
			if (candidate.text.Contains(phrase)) {
				weight += phrase.length;
			}
			if (weight > bestWeight) {
				best = candidate;
				bestWeight = weight;
			}
		}
		if (best !== null) {
			return best;
		}
		for (const section of entry.sections) {
			if (tokens.some((token) => section.title.Contains(token))) {
				return { section: section, text: section.text };
			}
		}
		if (tokens.some((token) => entry.keywords.Contains(token))) {
			return { section: null, text: new FoldedText('Palabras clave: ' + entry.keywords.original) };
		}
		return { section: null, text: entry.summary };
	}

	#TokenScore(entry, token) {
		let found = 0;
		if (entry.title.Contains(token)) {
			found += 10;
		}
		if (entry.keywords.Contains(token)) {
			found += 6;
		}
		if (entry.summary.Contains(token)) {
			found += 3;
		}
		for (const section of entry.sections) {
			if (section.title.Contains(token)) {
				found += 5;
			}
			if (section.text.Contains(token)) {
				found += 1;
			}
		}
		return found;
	}

	static #Join(route, title) {
		if (route == '') {
			return title;
		}
		return route + ' › ' + title;
	}
}

/**
 * El buscador de la ayuda (`[data-ay-help-search]`, con la dirección de los datos): muestra los resultados mientras se
 * escribe, se recorre con las flechas y Enter abre el elegido. Los datos se piden la primera vez que se usa.
 */
export class HelpSearch {
	#form;
	#input;
	#list;
	#http;
	#index = null;
	#loading = null;
	#results = [];
	#selected = -1;

	constructor(form, services) {
		this.#form = form;
		this.#http = services.http;
		this.#input = form.querySelector('input[type="search"]');
		this.#list = form.querySelector('.ay-ayuda-resultados');
		this.#input.addEventListener('focus', () => this.#Load());
		this.#input.addEventListener('input', () => this.Update());
		this.#input.addEventListener('keydown', (event) => this.#Key(event));
		form.addEventListener('submit', (event) => this.#Submit(event));
		form.ownerDocument.addEventListener('click', (event) => {
			if (form.contains(event.target) == false) {
				this.#Close();
			}
		});
	}

	async Update() {
		const text = this.#input.value.trim();
		if (HelpSearchIndex.Tokens(text).length == 0) {
			this.#Close();
			return;
		}
		const index = await this.#Load();
		if (this.#input.value.trim() != text) {
			return;
		}
		this.#results = index.Query(text);
		this.#selected = -1;
		this.#Draw(text);
	}

	#Load() {
		if (this.#loading === null) {
			this.#loading = this.#http.GetJson(this.#form.dataset.ayHelpSearch).then((data) => {
				this.#index = new HelpSearchIndex(data.entries);
				return this.#index;
			});
		}
		return this.#loading;
	}

	#Draw(text) {
		const document = this.#form.ownerDocument;
		this.#list.replaceChildren();
		if (this.#results.length == 0) {
			const empty = Dom.Create(document, 'li', { class: 'ay-ayuda-resultados__vacio' }, 'No hay temas que coincidan con «' + text + '».');
			this.#list.append(empty);
		}
		for (let i = 0; i < this.#results.length; i++) {
			this.#list.append(this.#Option(this.#results[i], i));
		}
		this.#list.hidden = false;
		this.#input.setAttribute('aria-expanded', 'true');
		this.#input.removeAttribute('aria-activedescendant');
	}

	#Option(result, position) {
		const document = this.#form.ownerDocument;
		const item = Dom.Create(document, 'li', { role: 'option', id: this.#input.id + '-opcion-' + position, 'aria-selected': 'false' });
		const link = Dom.Create(document, 'a', { class: 'ay-ayuda-resultado', href: result.url, tabindex: '-1' });
		if (result.route != '') {
			link.append(Dom.Create(document, 'span', { class: 'ay-ayuda-resultado__ruta' }, result.route));
		}
		link.append(HelpSearch.#Highlighted(document, 'ay-ayuda-resultado__titulo', result.title.original, result.titleParts));
		link.append(HelpSearch.#Highlighted(document, 'ay-ayuda-resultado__texto', result.excerpt.original, result.excerptParts));
		item.append(link);
		return item;
	}

	static #Highlighted(document, css, text, parts) {
		const span = Dom.Create(document, 'span', { class: css });
		let cursor = parts.start;
		if (parts.start > 0) {
			span.append('…');
		}
		for (const range of parts.ranges) {
			span.append(text.substring(cursor, range[0]));
			span.append(Dom.Create(document, 'mark', {}, text.substring(range[0], range[1])));
			cursor = range[1];
		}
		span.append(text.substring(cursor, parts.end));
		if (parts.end < text.length) {
			span.append('…');
		}
		return span;
	}

	#Key(event) {
		if (event.key == 'Escape') {
			this.#Close();
			return;
		}
		if ((event.key != 'ArrowDown' && event.key != 'ArrowUp') || this.#results.length == 0 || this.#list.hidden) {
			return;
		}
		event.preventDefault();
		let step = 1;
		if (event.key == 'ArrowUp') {
			step = -1;
		}
		this.#selected = (this.#selected + step + this.#results.length) % this.#results.length;
		const options = this.#list.querySelectorAll('[role="option"]');
		for (let i = 0; i < options.length; i++) {
			options[i].setAttribute('aria-selected', String(i == this.#selected));
			options[i].firstChild.setAttribute('aria-selected', String(i == this.#selected));
		}
		this.#input.setAttribute('aria-activedescendant', options[this.#selected].id);
		if (options[this.#selected].scrollIntoView) {
			options[this.#selected].scrollIntoView({ block: 'nearest' });
		}
	}

	#Submit(event) {
		event.preventDefault();
		if (this.#results.length == 0) {
			return;
		}
		let position = this.#selected;
		if (position < 0) {
			position = 0;
		}
		this.#form.ownerDocument.defaultView.location.assign(this.#results[position].url);
	}

	#Close() {
		this.#list.hidden = true;
		this.#input.setAttribute('aria-expanded', 'false');
		this.#input.removeAttribute('aria-activedescendant');
	}
}
