/**
 * El artículo de la ayuda mientras se edita: sus datos (`meta`), sus bloques (los de `HelpBlock::ToArray`) y las
 * imágenes elegidas que todavía no se guardaron. No conoce la página: el editor la dibuja a partir de este modelo.
 */
export class HelpDraft {
	#pending = new Map();
	#savedState;

	constructor(data) {
		this.meta = Object.assign({}, data.meta);
		this.blocks = data.blocks.map((block) => Object.assign({}, block));
		this.MarkSaved();
	}

	/** Hay cambios respecto de lo último guardado: un cambio que se deshace deja de contar. */
	get dirty() {
		return this.ToJson() != this.#savedState || this.PendingUploads().length > 0;
	}

	/**
	 * Registra lo que quedó en el servidor. Recibe lo que se envió y no lo que hay ahora, porque mientras se guardaba pudo
	 * haber otros cambios.
	 *
	 * @param {string} sent El `ToJson` enviado.
	 * @param {Array} uploads Las imágenes enviadas (`PendingUploads`).
	 */
	MarkSaved(sent = this.ToJson(), uploads = this.PendingUploads()) {
		for (const [file, image] of uploads) {
			if (this.#pending.get(file) === image) {
				this.#pending.delete(file);
			}
		}
		this.#savedState = sent;
	}

	SetMeta(key, value) {
		this.meta[key] = value.replace(/\s*\n\s*/g, ' ');
	}

	Insert(position, block) {
		this.blocks.splice(position, 0, block);
	}

	Remove(position) {
		const removed = this.blocks.splice(position, 1)[0];
		if (removed.type == 'image') {
			this.#pending.delete(removed.file);
		}
	}

	/** Mueve el bloque un lugar hacia arriba (`-1`) o hacia abajo (`1`); en los extremos no hace nada. */
	Move(position, offset) {
		const target = position + offset;
		if (target < 0 || target >= this.blocks.length) {
			return;
		}
		const moved = this.blocks[position];
		this.blocks[position] = this.blocks[target];
		this.blocks[target] = moved;
	}

	Update(position, changes) {
		Object.assign(this.blocks[position], changes);
	}

	/**
	 * Un nombre de archivo para una imagen nueva, a partir del nombre original: minúsculas, números y guiones, con la
	 * extensión de su formato y sin repetir el de otra captura del artículo.
	 */
	FileNameFor(originalName, mimeType) {
		const base = HelpDraft.Slug(originalName.replace(/\.[^.]*$/, '')) || 'captura';
		const extension = HelpDraft.Extension(mimeType);
		const used = this.blocks.filter((block) => block.type == 'image').map((block) => block.file);
		used.push(this.meta.cover);
		let name = base + '.' + extension;
		let number = 2;
		while (used.includes(name)) {
			name = base + '-' + number + '.' + extension;
			number++;
		}
		return name;
	}

	/** Agrega o reemplaza la imagen de una captura: se envía en el próximo guardado. */
	SetPendingImage(file, image) {
		this.#pending.set(file, image);
	}

	PendingImage(file) {
		if (this.#pending.has(file)) {
			return this.#pending.get(file);
		}
		return null;
	}

	/** Las medidas de las imágenes no guardadas, que el servidor usa para reservar su lugar en la vista previa. */
	PendingSizes() {
		const sizes = {};
		for (const [file, image] of this.#pending) {
			sizes[file] = { width: image.width, height: image.height };
		}
		return sizes;
	}

	/** Las imágenes no guardadas que siguen en uso (una captura quitada no se envía). */
	PendingUploads() {
		const used = this.blocks.filter((block) => block.type == 'image').map((block) => block.file);
		return Array.from(this.#pending.entries()).filter((entry) => used.includes(entry[0]));
	}

	ToJson() {
		return JSON.stringify({ meta: this.meta, blocks: this.blocks });
	}

	/** Las capturas sin resumen: el resumen es obligatorio. */
	ImagesWithoutSummary() {
		return this.blocks.filter((block) => block.type == 'image' && block.summary.trim() == '').map((block) => block.file);
	}

	static Slug(text) {
		return text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '');
	}

	static Extension(mimeType) {
		if (mimeType == 'image/jpeg') {
			return 'jpg';
		}
		if (mimeType == 'image/webp') {
			return 'webp';
		}
		return 'png';
	}
}
