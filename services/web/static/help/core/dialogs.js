import { Dom } from './dom.js';

/**
 * Los diálogos de la ayuda, sobre el elemento `<dialog>`.
 */
export class Dialogs {
	#document;

	constructor(document) {
		this.#document = document;
	}

	async Message(text) {
		await this.#Open('Aviso', this.#Paragraph(text), { accept: 'Cerrar', cancel: false, wide: false });
	}

	Confirm(text, options) {
		return this.ConfirmElement(this.#Paragraph(text), options);
	}

	ConfirmElement(element, options) {
		return this.#Open(options.title, element, { accept: options.accept, cancel: true, wide: options.wide === true });
	}

	async ShowElement(element, title, wide) {
		await this.#Open(title, element, { accept: 'Cerrar', cancel: false, wide: wide });
	}

	/** Resuelve el texto ingresado o `null` si se cancela. */
	async Prompt(options) {
		const container = Dom.Create(this.#document, 'div');
		container.append(Dom.Create(this.#document, 'label', { class: 'form-label', for: 'ay-dialogo-dato' }, options.label));
		const input = Dom.Create(this.#document, 'input', { class: 'form-control', id: 'ay-dialogo-dato', type: 'text' });
		if (options.value !== undefined) {
			input.value = options.value;
		}
		input.required = options.required === true;
		container.append(input);
		if (options.hint !== undefined) {
			container.append(Dom.Create(this.#document, 'p', { class: 'form-text' }, options.hint));
		}
		const accepted = await this.#Open(options.title, container, { accept: options.accept, cancel: true, wide: false });
		if (accepted == false) {
			return null;
		}
		return input.value;
	}

	#Paragraph(text) {
		return Dom.Create(this.#document, 'p', {}, text);
	}

	#Open(title, content, options) {
		const dialog = Dom.Create(this.#document, 'dialog', { class: 'ay-dialogo' });
		if (options.wide) {
			dialog.classList.add('ay-dialogo--ancho');
		}
		const form = Dom.Create(this.#document, 'form', { method: 'dialog' });
		form.append(Dom.Create(this.#document, 'h2', {}, title), content);
		const actions = Dom.Create(this.#document, 'div', { class: 'ay-dialogo__acciones' });
		if (options.cancel) {
			const cancel = Dom.Create(this.#document, 'button', { type: 'button', class: 'btn btn-light' }, 'Cancelar');
			cancel.addEventListener('click', () => dialog.close(''));
			actions.append(cancel);
		}
		actions.append(Dom.Create(this.#document, 'button', { type: 'submit', class: 'btn btn-primary', value: 'ok' }, options.accept));
		form.append(actions);
		dialog.append(form);
		this.#document.body.append(dialog);
		dialog.showModal();
		return new Promise((resolve) => {
			dialog.addEventListener('close', () => {
				dialog.remove();
				resolve(dialog.returnValue == 'ok');
			});
		});
	}
}
