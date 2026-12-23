import { Dom } from '../core/dom.js';

/**
 * Una captura de la ayuda (`[data-ay-capture]`, el botón que la contiene): al tocarla se muestra ampliada, completa y
 * sin recorte, en un diálogo.
 */
export class CaptureZoom {
	#button;
	#dialogs;

	constructor(button, services) {
		this.#button = button;
		this.#dialogs = services.dialogs;
		button.addEventListener('click', () => this.Show());
	}

	Show() {
		const image = this.#button.querySelector('img');
		const document = this.#button.ownerDocument;
		const figure = Dom.Create(document, 'figure', { class: 'm-0' });
		figure.append(Dom.Create(document, 'img', { src: image.currentSrc || image.src, alt: image.alt, class: 'img-fluid rounded' }));
		if (image.alt != '') {
			figure.append(Dom.Create(document, 'figcaption', { class: 'ay-chico ay-muted mt-2' }, image.alt));
		}
		return this.#dialogs.ShowElement(figure, 'Captura', true);
	}
}
