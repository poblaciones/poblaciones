/**
 * Las fichas de la portada de la ayuda (`[data-ay-help-cards]`, con la dirección que registra su uso). Las fichas marcadas
 * `[data-ay-card-extra]` llegan visibles, para quien no tiene JavaScript, y acá se ocultan detrás de «Ver más»
 * (`[data-ay-cards-more]`). Se informa al servidor qué se hizo con ellas: el clic en una ficha y el pedido de ver más,
 * que expone las ocultas. Se envía con `sendBeacon`, que sobrevive a la navegación hacia la ficha elegida.
 */
export class HelpCards {
	#root;
	#url;
	#navigator;
	#button;
	#extras;

	constructor(root) {
		this.#root = root;
		this.#url = root.dataset.ayHelpCards;
		this.#navigator = root.ownerDocument.defaultView.navigator;
		this.#button = root.ownerDocument.querySelector('[data-ay-cards-more]');
		this.#extras = [...root.querySelectorAll('[data-ay-card-extra]')];
		root.addEventListener('click', (event) => this.#OnClick(event));
		root.addEventListener('auxclick', (event) => this.#OnClick(event));
		if (this.#button !== null && this.#extras.length > 0) {
			this.#Collapse();
			this.#button.addEventListener('click', () => this.ShowAll());
		}
	}

	#Collapse() {
		for (const card of this.#extras) {
			card.hidden = true;
		}
		this.#button.hidden = false;
	}

	ShowAll() {
		for (const card of this.#extras) {
			card.hidden = false;
		}
		this.#button.hidden = true;
		this.#button.setAttribute('aria-expanded', 'true');
		this.#extras[0].querySelector('[data-ay-card-key]').focus();
		this.#Send({ kind: 'more' });
	}

	#OnClick(event) {
		const link = event.target.closest('[data-ay-card-key]');
		if (link !== null) {
			this.#Send({ kind: 'click', key: link.dataset.ayCardKey });
		}
	}

	#Send(fields) {
		const accepted = this.#navigator.sendBeacon(this.#url, new URLSearchParams(fields));
		if (accepted == false) {
			throw new Error('El navegador no pudo enviar el uso de las fichas de la ayuda.');
		}
	}
}
