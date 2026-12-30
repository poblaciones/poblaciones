const VISIBLE_MILLISECONDS = 4000;

/** El aviso al pie de la pantalla (`.ay-aviso-guardado`), que desaparece solo. */
export class SaveNotice {
	#element;
	#window;
	#timer = 0;

	constructor(documentRef) {
		this.#window = documentRef.defaultView;
		// Se agrega vacío para que los lectores de pantalla anuncien el texto cuando llegue.
		this.#element = documentRef.createElement('div');
		this.#element.className = 'ay-aviso-guardado';
		this.#element.setAttribute('role', 'status');
		documentRef.body.append(this.#element);
	}

	Show(text) {
		this.#window.clearTimeout(this.#timer);
		this.#element.textContent = text;
		this.#element.classList.add('is-visible');
		this.#timer = this.#window.setTimeout(() => this.#element.classList.remove('is-visible'), VISIBLE_MILLISECONDS);
	}
}
