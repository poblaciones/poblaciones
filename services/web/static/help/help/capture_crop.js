import { Dom } from '../core/dom.js';

const MINIMUM_SIZE = 5;
// Cuánto puede salir el recorte de la imagen por cada lado, en % de su tamaño. Coincide con HelpCrop::Margin.
const CROP_MARGIN = 25;
const LOWEST_EDGE = -CROP_MARGIN;
const HIGHEST_EDGE = 100 + CROP_MARGIN;
const KEY_STEP = 1;

/**
 * El cálculo del recorte: la zona visible en porcentajes (`[x, y, ancho, alto]`) después de arrastrarla (`move`), de
 * arrastrar una esquina (`no`, `ne`, `so`, `se`), que cambia dos bordes, o el centro de un lado (`n`, `s`, `e`, `o`),
 * que cambia solo ese. Puede salir de la imagen hasta el margen (lo de afuera se ve blanco) y no queda menor que el mínimo.
 */
export class CropGeometry {
	static Drag(start, mode, dx, dy) {
		let left = start[0];
		let top = start[1];
		let right = start[0] + start[2];
		let bottom = start[1] + start[3];
		if (mode == 'move') {
			left = CropGeometry.#Clamp(start[0] + dx, LOWEST_EDGE, HIGHEST_EDGE - start[2]);
			top = CropGeometry.#Clamp(start[1] + dy, LOWEST_EDGE, HIGHEST_EDGE - start[3]);
			right = left + start[2];
			bottom = top + start[3];
		}
		if (mode == 'no' || mode == 'so' || mode == 'o') {
			left = CropGeometry.#Clamp(start[0] + dx, LOWEST_EDGE, right - MINIMUM_SIZE);
		}
		if (mode == 'ne' || mode == 'se' || mode == 'e') {
			right = CropGeometry.#Clamp(right + dx, left + MINIMUM_SIZE, HIGHEST_EDGE);
		}
		if (mode == 'no' || mode == 'ne' || mode == 'n') {
			top = CropGeometry.#Clamp(start[1] + dy, LOWEST_EDGE, bottom - MINIMUM_SIZE);
		}
		if (mode == 'so' || mode == 'se' || mode == 's') {
			bottom = CropGeometry.#Clamp(bottom + dy, top + MINIMUM_SIZE, HIGHEST_EDGE);
		}
		return [left, top, right - left, bottom - top];
	}

	/** Redondea a enteros, como se guarda; la imagen completa equivale a no recortar (`null`). */
	static Normalize(crop) {
		// Se redondean los bordes y no las medidas, para que la suma no supere el margen.
		const left = Math.round(crop[0]);
		const top = Math.round(crop[1]);
		const rounded = [left, top, Math.round(crop[0] + crop[2]) - left, Math.round(crop[1] + crop[3]) - top];
		if (rounded[0] == 0 && rounded[1] == 0 && rounded[2] == 100 && rounded[3] == 100) {
			return null;
		}
		return rounded;
	}

	static #Clamp(value, minimum, maximum) {
		return Math.min(Math.max(value, minimum), maximum);
	}
}

/**
 * El diálogo para recortar una captura: la imagen completa con la zona visible marcada, que se arrastra con el puntero o
 * se mueve con las flechas (con Mayúsculas, las flechas cambian el tamaño).
 */
export class CaptureCrop {
	#dialogs;
	#document;
	#crop;
	#frame;
	#canvas;
	#area;
	#drag = null;

	constructor(document, dialogs) {
		this.#document = document;
		this.#dialogs = dialogs;
	}

	/** Resuelve el recorte elegido (`null` para la imagen completa) o `undefined` si se cancela. */
	async Ask(imageUrl, crop) {
		this.#crop = [0, 0, 100, 100];
		if (crop !== null) {
			this.#crop = crop.slice();
		}
		const accepted = await this.#dialogs.ConfirmElement(this.#Build(imageUrl), { title: 'Recortar la captura', accept: 'Aplicar el recorte', wide: true });
		if (accepted == false) {
			return undefined;
		}
		return CropGeometry.Normalize(this.#crop);
	}

	#Build(imageUrl) {
		const container = Dom.Create(this.#document, 'div');
		const box = Dom.Create(this.#document, 'div', { class: 'ay-recorte-contenedor' });
		this.#frame = Dom.Create(this.#document, 'div', { class: 'ay-recorte' });
		this.#frame.append(Dom.Create(this.#document, 'img', { src: imageUrl, alt: '', draggable: 'false' }));
		this.#area = Dom.Create(this.#document, 'div', { class: 'ay-recorte__area', 'data-asa': 'move', tabindex: '0', role: 'slider', 'aria-label': 'Zona visible de la captura' });
		for (const handle of ['no', 'ne', 'so', 'se', 'n', 's', 'e', 'o']) {
			this.#area.append(Dom.Create(this.#document, 'span', { class: 'ay-recorte__asa', 'data-asa': handle }));
		}
		this.#canvas = Dom.Create(this.#document, 'div', { class: 'ay-recorte__lienzo' });
		this.#canvas.append(this.#area);
		this.#frame.append(this.#canvas);
		box.append(this.#frame);
		container.append(box);
		container.append(Dom.Create(this.#document, 'p', { class: 'ay-chico ay-muted mt-2 mb-0' },
			'Arrastre el recuadro, sus esquinas o el centro de cada lado; con el teclado, las flechas lo mueven y Mayúsculas con las flechas cambia su tamaño. Puede extenderlo más allá de la imagen: esa parte queda en blanco. El archivo no se modifica.'));
		this.#frame.addEventListener('pointerdown', (event) => this.#Start(event));
		this.#frame.addEventListener('pointermove', (event) => this.#Continue(event));
		this.#frame.addEventListener('pointerup', () => {
			this.#drag = null;
		});
		this.#area.addEventListener('keydown', (event) => this.#Key(event));
		this.#Draw();
		return container;
	}

	#Start(event) {
		const handle = event.target.closest('[data-asa]');
		if (handle === null) {
			return;
		}
		event.preventDefault();
		if (this.#frame.setPointerCapture) {
			this.#frame.setPointerCapture(event.pointerId);
		}
		this.#drag = { mode: handle.dataset.asa, x: event.clientX, y: event.clientY, start: this.#crop.slice(), rect: this.#canvas.getBoundingClientRect() };
	}

	#Continue(event) {
		if (this.#drag === null || this.#drag.rect.width == 0) {
			return;
		}
		const dx = (event.clientX - this.#drag.x) / this.#drag.rect.width * 100;
		const dy = (event.clientY - this.#drag.y) / this.#drag.rect.height * 100;
		this.#crop = CropGeometry.Drag(this.#drag.start, this.#drag.mode, dx, dy);
		this.#Draw();
	}

	#Key(event) {
		const moves = { ArrowLeft: [-KEY_STEP, 0], ArrowRight: [KEY_STEP, 0], ArrowUp: [0, -KEY_STEP], ArrowDown: [0, KEY_STEP] };
		const move = moves[event.key];
		if (move === undefined) {
			return;
		}
		event.preventDefault();
		let mode = 'move';
		if (event.shiftKey) {
			mode = 'se';
		}
		this.#crop = CropGeometry.Drag(this.#crop, mode, move[0], move[1]);
		this.#Draw();
	}

	#Draw() {
		this.#area.style.setProperty('--ay-area-x', this.#crop[0] + '%');
		this.#area.style.setProperty('--ay-area-y', this.#crop[1] + '%');
		this.#area.style.setProperty('--ay-area-w', this.#crop[2] + '%');
		this.#area.style.setProperty('--ay-area-h', this.#crop[3] + '%');
		this.#area.setAttribute('aria-valuetext', 'Desde ' + Math.round(this.#crop[0]) + ' % a la izquierda y ' + Math.round(this.#crop[1])
			+ ' % arriba; ' + Math.round(this.#crop[2]) + ' % de ancho y ' + Math.round(this.#crop[3]) + ' % de alto.');
	}
}
