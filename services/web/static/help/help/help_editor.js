import { CaptureCrop } from './capture_crop.js';
import { CaptureZoom } from './capture_zoom.js';
import { Dom } from '../core/dom.js';
import { HelpDraft } from './help_draft.js';
import { TextFormatting } from '../core/text_formatting.js';

const PREVIEW_DELAY = 400;
const OLD_CAPTURE_DAYS = 365;
const WIDTHS = [33, 50, 80, 100];
const BLOCK_LABELS = { text: 'Texto', image: 'Captura', note: 'Nota', warning: 'Advertencia' };
const NEW_TEXT = '## Apartado nuevo\n\nTexto del apartado.';
const NEW_NOTE = 'Texto de la nota.';

/**
 * El editor de un artículo de la ayuda (`article[data-ay-help-editor]`, con los datos de `HelpPage::EditorData`). Solo
 * se activa para quien administra el sitio y donde la ayuda es editable. Agrega la ficha del artículo, las herramientas
 * de cada bloque (editar, insertar debajo, subir, bajar y quitar) y el agregado al final. El servidor dibuja los bloques
 * (`?preview`), de modo que lo que se ve al editar es lo que se publica; el editor guarda el artículo entero (`?save`).
 */
export class HelpEditor {
	#article;
	#data;
	#http;
	#dialogs;
	#document;
	#window;
	#draft;
	#body;
	#status;
	#sourceButton;
	#fileInput;
	#imageTarget = null;
	#editingText = -1;
	#editingImage = -1;
	#openText = null;
	#showingSource = false;
	#previewTimer = 0;
	#leaveGuard;

	constructor(article, services) {
		this.#article = article;
		this.#http = services.http;
		this.#dialogs = services.dialogs;
		this.#document = article.ownerDocument;
		this.#window = this.#document.defaultView;
		this.#data = JSON.parse(article.dataset.ayHelpEditor);
		this.#draft = new HelpDraft(this.#data);
		this.#body = article.querySelector('[data-ay-help-body]');
		article.classList.add('ay-ayuda-edicion');
		this.#BuildCard();
		this.#BuildFileInput();
		this.#Decorate(false);
		this.#leaveGuard = (event) => {
			if (this.#draft.dirty) {
				event.preventDefault();
				event.returnValue = '';
			}
		};
		this.#window.addEventListener('beforeunload', this.#leaveGuard);
	}

	/** Lo que se guardó o descartó ya no debe avisar al salir, aunque algún evento tardío marque el borrador. */
	#AllowLeaving() {
		this.#window.removeEventListener('beforeunload', this.#leaveGuard);
	}

	get Draft() {
		return this.#draft;
	}

	// ***** Ficha del artículo *****

	#BuildCard() {
		const card = Dom.Create(this.#document, 'details', { class: 'ay-panel ay-panel--celeste ay-ayuda-ficha' });
		const summary = Dom.Create(this.#document, 'summary');
		summary.append(Dom.Create(this.#document, 'span', { class: 'ay-ayuda-ficha__titulo' }, 'Datos del artículo'));
		summary.append(Dom.Create(this.#document, 'code', { class: 'ay-chico' }, this.#data.file));
		card.append(summary);
		const body = Dom.Create(this.#document, 'div', { class: 'ay-panel__cuerpo' });
		const fields = Dom.Create(this.#document, 'div', { class: 'ay-ayuda-ficha__campos' });
		fields.append(this.#MetaInput('title', 'Título', 'input', '', false));
		fields.append(this.#StatusField());
		fields.append(this.#MetaInput('summary', 'Resumen', 'textarea', 'Una o dos oraciones. Se muestra bajo el título y en los resultados del buscador.', true));
		fields.append(this.#MetaInput('keywords', 'Palabras clave', 'input', 'Separadas por comas: los términos y sinónimos con que alguien buscaría el tema y los rótulos de la pantalla.', true));
		fields.append(this.#GotoField());
		if (this.#data.siblings.length > 0) {
			fields.append(this.#PlaceField());
		}
		if (this.#data.kind == 'module') {
			fields.append(this.#MetaInput('icon', 'Ícono del módulo', 'input', 'Nombre de un ícono de Font Awesome, sin el prefijo «fa-» (por ejemplo, map).', false));
		}
		fields.append(this.#MetaInput('code', 'Código relacionado', 'textarea', 'Rutas de las clases, controladores o plantillas que el artículo describe, separadas por comas. La herramienta de revisión las usa para indicar qué ayuda revisar cuando cambian.', true));
		body.append(fields);
		body.append(Dom.Create(this.#document, 'p', { class: 'ay-ayuda-ficha__archivo' }, 'Capturas en ' + this.#data.imageFolder + '/'));
		card.append(body);

		const actions = Dom.Create(this.#document, 'div', { class: 'ay-ayuda-ficha__acciones mb-4' });
		actions.append(this.#Button('btn btn-accent', 'check', 'Guardar', () => this.Save()));
		this.#sourceButton = this.#Button('btn btn-light', 'code', 'Ver la fuente', () => this.ToggleSource());
		actions.append(this.#sourceButton);
		actions.append(this.#Button('btn btn-light', 'plus', 'Agregar un artículo', () => this.CreateEntry()));
		if (this.#data.kind == 'entry') {
			actions.append(this.#Button('btn btn-ghost', 'trash', 'Eliminar el artículo', () => this.DeleteEntry()));
		}
		actions.append(this.#Button('btn btn-ghost', '', 'Descartar los cambios', () => this.Discard()));
		this.#status = Dom.Create(this.#document, 'span', { class: 'ay-ayuda-ficha__estado', role: 'status' });
		actions.append(this.#status);

		const breadcrumb = this.#article.querySelector('.ay-ruta');
		breadcrumb.after(card, actions);
	}

	#MetaInput(key, label, tag, hint, wide) {
		const id = 'ayuda-dato-' + key;
		const control = Dom.Create(this.#document, tag, { class: 'form-control', id: id });
		if (tag == 'textarea') {
			control.setAttribute('rows', '2');
		}
		control.value = this.#draft.meta[key] || '';
		control.addEventListener('input', () => {
			this.#draft.SetMeta(key, control.value);
			this.#MarkDirty();
		});
		return this.#Field(id, label, control, hint, wide);
	}

	#StatusField() {
		const select = Dom.Create(this.#document, 'select', { class: 'form-select', id: 'ayuda-dato-status' });
		select.append(Dom.Create(this.#document, 'option', { value: 'published' }, 'Publicado'));
		select.append(Dom.Create(this.#document, 'option', { value: 'draft' }, 'Borrador (solo lo ve la administración)'));
		select.value = this.#draft.meta.status || 'published';
		select.addEventListener('change', () => {
			this.#draft.SetMeta('status', select.value);
			this.#MarkDirty();
		});
		return this.#Field(select.id, 'Estado', select, '', false);
	}

	#GotoField() {
		const select = Dom.Create(this.#document, 'select', { class: 'form-select', id: 'ayuda-dato-goto' });
		select.append(Dom.Create(this.#document, 'option', { value: '' }, 'Sin botón'));
		for (const destination of this.#data.destinations) {
			select.append(Dom.Create(this.#document, 'option', { value: destination.key }, destination.text + ' (' + destination.key + ')'));
		}
		select.value = this.#draft.meta.goto || '';
		select.addEventListener('change', () => {
			this.#draft.SetMeta('goto', select.value);
			this.#MarkDirty();
		});
		return this.#Field(select.id, 'Botón «Ir a…»', select, 'Lleva a la pantalla que el artículo explica. Se ve al guardar.', false);
	}

	#PlaceField() {
		const select = Dom.Create(this.#document, 'select', { class: 'form-select', id: 'ayuda-dato-ubicacion' });
		select.append(Dom.Create(this.#document, 'option', { value: '-' }, 'Mantener el lugar actual'));
		select.append(Dom.Create(this.#document, 'option', { value: '' }, 'Al comienzo'));
		for (const sibling of this.#data.siblings) {
			select.append(Dom.Create(this.#document, 'option', { value: sibling.slug }, 'A continuación de «' + sibling.title + '»'));
		}
		select.addEventListener('change', () => this.MoveEntry(select.value));
		return this.#Field(select.id, 'Ubicación', select, 'Se aplica en el momento: renumera el prefijo de los archivos de este nivel.', false);
	}

	#Field(id, label, control, hint, wide) {
		let css = 'ay-campo';
		if (wide) {
			css += ' ay-ayuda-ficha__ancho';
		}
		const field = Dom.Create(this.#document, 'div', { class: css });
		field.append(Dom.Create(this.#document, 'label', { class: 'form-label', for: id }, label));
		field.append(control);
		if (hint != '') {
			field.append(Dom.Create(this.#document, 'p', { class: 'form-text' }, hint));
		}
		return field;
	}

	#Button(css, icon, text, action) {
		const button = Dom.Create(this.#document, 'button', { type: 'button', class: css });
		if (icon != '') {
			button.append(Dom.Create(this.#document, 'i', { class: 'fas fa-' + icon, 'aria-hidden': 'true' }));
		}
		button.append(text);
		button.addEventListener('click', action);
		return button;
	}

	#IconButton(icon, label, action) {
		const button = Dom.Create(this.#document, 'button', { type: 'button', class: 'btn btn-light btn-icono', 'aria-label': label, title: label });
		button.append(Dom.Create(this.#document, 'i', { class: 'fas fa-' + icon, 'aria-hidden': 'true' }));
		button.addEventListener('click', action);
		return button;
	}

	#MarkDirty() {
		this.#status.textContent = '';
		if (this.#draft.dirty) {
			this.#status.textContent = 'Cambios sin guardar';
		}
	}

	// ***** Bloques *****

	/**
	 * @param {boolean} redrawn Los bloques vienen de la vista previa: sus capturas todavía no se pueden ampliar.
	 */
	#Decorate(redrawn) {
		const blocks = this.#body.querySelectorAll('.ay-bloque[data-ay-block]');
		for (const element of blocks) {
			const position = Number(element.dataset.ayBlock);
			const block = this.#draft.blocks[position];
			element.prepend(this.#Tools(block, position));
			if (block.type == 'image') {
				element.append(this.#CaptureData(block));
				if (position == this.#editingImage) {
					element.append(this.#ImagePanel(block, position));
				}
			}
			if (position == this.#editingText) {
				this.#OpenTextEditor(element, block, position);
			}
		}
		if (redrawn) {
			for (const button of this.#body.querySelectorAll('[data-ay-capture]')) {
				new CaptureZoom(button, { dialogs: this.#dialogs });
			}
		}
		for (const image of this.#body.querySelectorAll('[data-ay-pending-image]')) {
			const pending = this.#draft.PendingImage(image.dataset.ayPendingImage);
			if (pending !== null) {
				image.src = pending.url;
			}
		}
		this.#body.append(this.#AddBar());
	}

	#Tools(block, position) {
		const tools = Dom.Create(this.#document, 'div', { class: 'ay-bloque__herramientas' });
		tools.append(Dom.Create(this.#document, 'span', { class: 'ay-bloque__tipo' }, BLOCK_LABELS[block.type]));
		tools.append(this.#Button('btn btn-light', 'pencil-alt', 'Editar', () => this.Edit(position)));
		tools.append(this.#InsertMenu(position + 1, 'Insertar debajo'));
		if (position > 0) {
			tools.append(this.#IconButton('arrow-up', 'Subir', () => this.MoveBlock(position, -1)));
		}
		if (position < this.#draft.blocks.length - 1) {
			tools.append(this.#IconButton('arrow-down', 'Bajar', () => this.MoveBlock(position, 1)));
		}
		tools.append(this.#IconButton('trash', 'Quitar', () => this.RemoveBlock(position)));
		return tools;
	}

	#InsertMenu(position, label) {
		const menu = Dom.Create(this.#document, 'details', { class: 'ay-menu ay-menu--derecha' });
		const summary = Dom.Create(this.#document, 'summary', { class: 'btn btn-light btn-icono', 'aria-label': label, title: label });
		summary.append(Dom.Create(this.#document, 'i', { class: 'fas fa-plus', 'aria-hidden': 'true' }));
		menu.append(summary);
		const panel = Dom.Create(this.#document, 'div', { class: 'ay-menu__panel' });
		panel.append(Dom.Create(this.#document, 'div', { class: 'ay-menu__titulo' }, label));
		const options = [['text', 'paragraph', 'Texto'], ['image', 'image', 'Captura'], ['note', 'info-circle', 'Nota'], ['warning', 'exclamation-triangle', 'Advertencia']];
		for (const option of options) {
			const item = this.#Button('ay-menu__item w-100 border-0 bg-transparent text-start', option[1], option[2], () => {
				menu.open = false;
				this.Insert(position, option[0]);
			});
			panel.append(item);
		}
		menu.append(panel);
		return menu;
	}

	#AddBar() {
		const bar = Dom.Create(this.#document, 'div', { class: 'ay-agregar-bloque' });
		bar.append(Dom.Create(this.#document, 'span', {}, 'Agregar al final:'));
		const end = this.#draft.blocks.length;
		bar.append(this.#Button('btn btn-light', 'paragraph', 'Texto', () => this.Insert(end, 'text')));
		bar.append(this.#Button('btn btn-light', 'image', 'Captura', () => this.Insert(end, 'image')));
		bar.append(this.#Button('btn btn-light', 'info-circle', 'Nota', () => this.Insert(end, 'note')));
		return bar;
	}

	#CaptureData(block) {
		const data = Dom.Create(this.#document, 'div', { class: 'ay-captura__datos' });
		let captured = 'Sin fecha de captura';
		if (block.captured != '') {
			captured = 'Captura del ' + block.captured.split('-').reverse().join('/');
		}
		data.append(Dom.Create(this.#document, 'span', {}, captured));
		if (HelpEditor.DaysSince(block.captured, new this.#window.Date()) > OLD_CAPTURE_DAYS) {
			data.append(Dom.Create(this.#document, 'span', { class: 'ay-tipo ay-tipo--naranja' }, 'Más de un año'));
		}
		data.append(Dom.Create(this.#document, 'code', {}, this.#data.imageFolder + '/' + block.file));
		let summary = 'Falta el resumen.';
		if (block.summary != '') {
			summary = 'Resumen: ' + block.summary;
		}
		data.append(Dom.Create(this.#document, 'p', { class: 'ay-captura__resumen' }, summary));
		return data;
	}

	static DaysSince(isoDate, now) {
		if (/^\d{4}-\d{2}-\d{2}$/.test(isoDate) == false) {
			return 0;
		}
		const parts = isoDate.split('-').map(Number);
		const date = Date.UTC(parts[0], parts[1] - 1, parts[2]);
		const today = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
		return Math.round((today - date) / 86400000);
	}

	Edit(position) {
		const block = this.#draft.blocks[position];
		if (block.type == 'image') {
			this.#editingImage = position;
			this.#editingText = -1;
			return this.Refresh();
		}
		this.#editingText = position;
		this.#editingImage = -1;
		return this.Refresh();
	}

	Insert(position, type) {
		if (type == 'image') {
			this.#imageTarget = { position: position, replace: false };
			this.#fileInput.value = '';
			this.#fileInput.click();
			return Promise.resolve();
		}
		let markdown = NEW_TEXT;
		if (type != 'text') {
			markdown = NEW_NOTE;
		}
		this.#draft.Insert(position, { type: type, markdown: markdown });
		this.#editingText = position;
		this.#editingImage = -1;
		this.#MarkDirty();
		return this.Refresh();
	}

	MoveBlock(position, offset) {
		this.#draft.Move(position, offset);
		this.#editingText = -1;
		this.#editingImage = -1;
		this.#MarkDirty();
		return this.Refresh();
	}

	async RemoveBlock(position) {
		let text = 'Se quitará este bloque del artículo.';
		if (this.#draft.blocks[position].type == 'image') {
			text = 'Se quitará la captura del artículo. Al guardar, también se elimina su archivo.';
		}
		const accepted = await this.#dialogs.Confirm(text, { title: 'Quitar el bloque', accept: 'Quitar' });
		if (accepted == false) {
			return;
		}
		this.#draft.Remove(position);
		this.#editingText = -1;
		this.#editingImage = -1;
		this.#MarkDirty();
		await this.Refresh();
	}

	/** Vuelve a dibujar los bloques con el servidor. */
	async Refresh() {
		const result = await this.#Preview(this.#draft.blocks);
		if (result === null) {
			return;
		}
		this.#body.innerHTML = result.html;
		this.#Decorate(true);
	}

	async #Preview(blocks) {
		const fields = {
			path: this.#data.path,
			document: JSON.stringify({ meta: this.#draft.meta, blocks: blocks }),
			pending: JSON.stringify(this.#draft.PendingSizes()),
		};
		try {
			return await this.#http.PostForm(this.#data.urls.preview, fields);
		} catch (error) {
			await this.#ShowServerMessage(error);
			return null;
		}
	}

	async #ShowServerMessage(error) {
		if (error.name != 'ServerMessageError') {
			throw error;
		}
		await this.#dialogs.Message(error.message);
	}

	// ***** Edición de texto, notas y advertencias *****

	#OpenTextEditor(element, block, position) {
		const editor = Dom.Create(this.#document, 'div', { class: 'ay-bloque-editor' });
		if (block.type != 'text') {
			editor.append(this.#NoticeType(block));
		}
		const textarea = Dom.Create(this.#document, 'textarea', { class: 'form-control', id: 'ayuda-bloque-' + position });
		textarea.value = block.markdown;
		HelpEditor.FitRows(textarea);
		const preview = Dom.Create(this.#document, 'div', { class: 'ay-bloque-editor__vista' });
		editor.append(this.#FormatBar(textarea));
		editor.append(Dom.Create(this.#document, 'label', { class: 'visually-hidden', for: textarea.id }, 'Texto del bloque'));
		editor.append(textarea);
		editor.append(Dom.Create(this.#document, 'p', { class: 'ay-bloque-editor__rotulo' }, 'Vista previa'));
		editor.append(preview);
		const actions = Dom.Create(this.#document, 'div', { class: 'ay-bloque-editor__acciones' });
		actions.append(this.#Button('btn btn-light btn-sm', '', 'Cancelar', () => this.#CloseEditors()));
		actions.append(this.#Button('btn btn-primary btn-sm', '', 'Listo', () => this.#ApplyText(position, textarea.value, editor)));
		editor.append(actions);
		textarea.addEventListener('input', () => {
			HelpEditor.FitRows(textarea);
			this.#SchedulePreview(block, textarea, preview, editor);
		});

		for (const child of Array.from(element.children)) {
			if (child.classList.contains('ay-bloque__herramientas') == false) {
				child.remove();
			}
		}
		element.querySelector('.ay-bloque__herramientas').remove();
		element.append(editor);
		this.#openText = { position: position, textarea: textarea, editor: editor };
		this.#SchedulePreview(block, textarea, preview, editor);
		textarea.focus();
	}

	/** El alto del área de texto acompaña al contenido (unos 70 caracteres por renglón), entre 6 y 30 renglones. */
	static FitRows(textarea) {
		let lines = 1;
		for (const line of textarea.value.split('\n')) {
			lines += Math.max(1, Math.ceil(line.length / 70));
		}
		textarea.setAttribute('rows', String(Math.min(30, Math.max(6, lines))));
	}

	#NoticeType(block) {
		const select = Dom.Create(this.#document, 'select', { class: 'form-select', id: 'ayuda-tipo-aviso' });
		select.append(Dom.Create(this.#document, 'option', { value: 'note' }, 'Nota (celeste)'));
		select.append(Dom.Create(this.#document, 'option', { value: 'warning' }, 'Advertencia (naranja)'));
		select.value = block.type;
		select.dataset.ayNoticeType = '';
		return this.#Field(select.id, 'Tipo', select, '', false);
	}

	#FormatBar(textarea) {
		const bar = Dom.Create(this.#document, 'div', { class: 'ay-bloque-editor__barra', role: 'toolbar', 'aria-label': 'Formato' });
		const apply = (transform) => {
			const result = transform({ value: textarea.value, start: textarea.selectionStart, end: textarea.selectionEnd });
			textarea.value = result.value;
			textarea.focus();
			textarea.setSelectionRange(result.start, result.end);
			textarea.dispatchEvent(new this.#window.Event('input'));
		};
		bar.append(this.#IconButton('bold', 'Negrita', () => apply((state) => TextFormatting.Wrap(state, '**', '**', 'texto destacado'))));
		bar.append(this.#IconButton('italic', 'Cursiva', () => apply((state) => TextFormatting.Wrap(state, '*', '*', 'texto'))));
		bar.append(this.#IconButton('heading', 'Subtítulo', () => apply((state) => TextFormatting.PrefixLines(state, '## '))));
		bar.append(this.#IconButton('list-ul', 'Viñetas', () => apply((state) => TextFormatting.PrefixLines(state, '- '))));
		bar.append(this.#IconButton('list-ol', 'Lista numerada', () => apply((state) => TextFormatting.NumberLines(state))));
		bar.append(this.#IconButton('link', 'Enlace a otro sitio', async () => {
			const url = await this.#dialogs.Prompt({ title: 'Enlace a otro sitio', label: 'Dirección', singleLine: true, value: 'https://', required: true, accept: 'Insertar' });
			if (url !== null) {
				apply((state) => TextFormatting.Wrap(state, '[', '](' + url.trim() + ')', 'texto del enlace'));
			}
		}));
		bar.append(this.#LinkMenu('book', 'Enlace a la ayuda', this.#data.pages.map((page) => [page.title, 'help:' + page.path]), apply));
		bar.append(this.#LinkMenu('external-link-alt', 'Ir a…', this.#data.destinations.map((destination) => [destination.text, 'goto:' + destination.key]), apply));
		return bar;
	}

	#LinkMenu(icon, label, targets, apply) {
		const menu = Dom.Create(this.#document, 'details', { class: 'ay-menu' });
		const summary = Dom.Create(this.#document, 'summary', { class: 'btn btn-light btn-sm' });
		summary.append(Dom.Create(this.#document, 'i', { class: 'fas fa-' + icon, 'aria-hidden': 'true' }));
		summary.append(label);
		menu.append(summary);
		const panel = Dom.Create(this.#document, 'div', { class: 'ay-menu__panel' });
		for (const target of targets) {
			panel.append(this.#Button('ay-menu__item w-100 border-0 bg-transparent text-start', '', target[0], () => {
				menu.open = false;
				apply((state) => TextFormatting.Wrap(state, '[', '](' + target[1] + ')', target[0]));
			}));
		}
		menu.append(panel);
		return menu;
	}

	#SchedulePreview(block, textarea, preview, editor) {
		this.#window.clearTimeout(this.#previewTimer);
		this.#previewTimer = this.#window.setTimeout(async () => {
			const type = this.#EditedType(block, editor);
			const result = await this.#Preview([{ type: type, markdown: textarea.value }]);
			if (result !== null) {
				preview.innerHTML = result.html;
			}
		}, PREVIEW_DELAY);
	}

	#EditedType(block, editor) {
		const select = editor.querySelector('[data-ay-notice-type]');
		if (select === null) {
			return block.type;
		}
		return select.value;
	}

	#ApplyText(position, markdown, editor) {
		const changes = { markdown: markdown.trim() };
		const select = editor.querySelector('[data-ay-notice-type]');
		if (select !== null) {
			changes.type = select.value;
		}
		this.#draft.Update(position, changes);
		this.#MarkDirty();
		return this.#CloseEditors();
	}

	#CloseEditors() {
		this.#window.clearTimeout(this.#previewTimer);
		this.#editingText = -1;
		this.#editingImage = -1;
		this.#openText = null;
		return this.Refresh();
	}

	// ***** Capturas *****

	#BuildFileInput() {
		this.#fileInput = Dom.Create(this.#document, 'input', { type: 'file', accept: 'image/png,image/jpeg,image/webp', class: 'visually-hidden', tabindex: '-1', 'aria-hidden': 'true' });
		this.#fileInput.addEventListener('change', () => this.#ImageChosen());
		this.#article.append(this.#fileInput);
	}

	#ImagePanel(block, position) {
		const panel = Dom.Create(this.#document, 'div', { class: 'ay-captura__edicion' });
		const buttons = Dom.Create(this.#document, 'div', { class: 'd-flex flex-wrap gap-2' });
		buttons.append(this.#Button('btn btn-light btn-sm', 'sync', 'Reemplazar la imagen', () => {
			this.#imageTarget = { position: position, replace: true };
			this.#fileInput.value = '';
			this.#fileInput.click();
		}));
		buttons.append(this.#Button('btn btn-light btn-sm', 'crop', 'Recortar', () => this.Crop(position)));
		if (block.crop !== null) {
			buttons.append(this.#Button('btn btn-ghost btn-sm', '', 'Quitar el recorte', () => this.#ChangeImage(position, { crop: null })));
		}
		panel.append(buttons);

		const widths = Dom.Create(this.#document, 'div', { class: 'ay-segmentado', role: 'group', 'aria-label': 'Ancho en el artículo' });
		const options = WIDTHS.slice();
		if (options.includes(block.width) == false) {
			options.push(block.width);
			options.sort((a, b) => a - b);
		}
		for (const width of options) {
			const button = Dom.Create(this.#document, 'button', { type: 'button', 'aria-pressed': String(block.width == width) }, width + ' %');
			if (block.width == width) {
				button.classList.add('is-active');
			}
			button.addEventListener('click', () => this.#ChangeImage(position, { width: width }));
			widths.append(button);
		}
		const widthField = Dom.Create(this.#document, 'div', { class: 'ay-campo' });
		widthField.append(Dom.Create(this.#document, 'span', { class: 'form-label mb-0' }, 'Ancho en el artículo'));
		widthField.append(widths);
		widthField.append(Dom.Create(this.#document, 'p', { class: 'form-text' }, 'En el celular las capturas ocupan siempre el ancho completo.'));
		panel.append(widthField);
		panel.append(this.#SizeField(block, position));

		const summary = Dom.Create(this.#document, 'textarea', { class: 'form-control', id: 'ayuda-resumen-' + position, rows: '3' });
		summary.value = block.summary;
		summary.addEventListener('input', () => {
			this.#draft.Update(position, { summary: summary.value.replace(/\s*\n\s*/g, ' ') });
			this.#MarkDirty();
		});
		panel.append(this.#Field(summary.id, 'Resumen', summary, 'Qué muestra la captura y qué está resaltado. Es el texto alternativo de la imagen y permite entender el artículo sin verla.', false));

		const caption = Dom.Create(this.#document, 'input', { class: 'form-control', id: 'ayuda-pie-' + position });
		caption.value = block.caption;
		caption.addEventListener('input', () => {
			this.#draft.Update(position, { caption: caption.value });
			this.#MarkDirty();
		});
		panel.append(this.#Field(caption.id, 'Pie visible (optativo)', caption, '', false));

		const actions = Dom.Create(this.#document, 'div', { class: 'ay-bloque-editor__acciones' });
		actions.append(this.#Button('btn btn-primary btn-sm', '', 'Listo', () => this.#CloseEditors()));
		panel.append(actions);
		return panel;
	}

	#SizeField(block, position) {
		const id = 'ayuda-tamano-' + position;
		const range = Dom.Create(this.#document, 'input', { type: 'range', class: 'form-range', id: id, min: '80', max: '900', step: '10' });
		const number = Dom.Create(this.#document, 'input', { type: 'number', class: 'form-control ay-tamano__numero', min: '80', max: '2000', step: '10', 'aria-label': 'Tamaño fijo en píxeles', placeholder: 'Automático' });
		if (block.size > 0) {
			range.value = String(block.size);
			number.value = String(block.size);
		} else {
			range.value = '900';
		}
		const figure = this.#body.querySelector('.ay-bloque[data-ay-block="' + position + '"] .ay-captura');
		const preview = (value) => {
			this.#draft.Update(position, { size: value });
			this.#MarkDirty();
			if (figure !== null) {
				figure.style.setProperty('--ay-captura-natural', value + 'px');
			}
		};
		range.addEventListener('input', () => {
			number.value = range.value;
			preview(Number(range.value));
		});
		number.addEventListener('change', () => {
			const value = Number(number.value);
			if (value >= 80 && value <= 2000) {
				range.value = number.value;
				preview(value);
			} else {
				this.#ChangeImage(position, { size: 0 });
			}
		});
		const controls = Dom.Create(this.#document, 'div', { class: 'ay-tamano' });
		controls.append(range, number, this.#Button('btn btn-ghost btn-sm', '', 'Automático', () => this.#ChangeImage(position, { size: 0 })));
		const field = Dom.Create(this.#document, 'div', { class: 'ay-campo' });
		field.append(Dom.Create(this.#document, 'label', { class: 'form-label mb-0', for: id }, 'Redimensionar (tamaño fijo en píxeles)'));
		field.append(controls);
		field.append(Dom.Create(this.#document, 'p', { class: 'form-text' }, 'Muestra la captura más chica sin modificar el archivo. No supera el ancho elegido arriba.'));
		return field;
	}

	#ChangeImage(position, changes) {
		this.#draft.Update(position, changes);
		this.#MarkDirty();
		return this.Refresh();
	}

	async Crop(position) {
		const block = this.#draft.blocks[position];
		const crop = await new CaptureCrop(this.#document, this.#dialogs).Ask(this.#ImageUrl(block), block.crop);
		if (crop === undefined) {
			return;
		}
		await this.#ChangeImage(position, { crop: crop });
	}

	#ImageUrl(block) {
		const pending = this.#draft.PendingImage(block.file);
		if (pending !== null) {
			return pending.url;
		}
		const image = this.#body.querySelector('.ay-bloque[data-ay-block="' + this.#draft.blocks.indexOf(block) + '"] img');
		if (image === null) {
			return '';
		}
		return image.src;
	}

	async #ImageChosen() {
		const file = this.#fileInput.files[0];
		const target = this.#imageTarget;
		if (file === undefined || target === null) {
			return;
		}
		const url = this.#window.URL.createObjectURL(file);
		const size = await this.#ImageSize(url);
		const today = HelpEditor.Today(new this.#window.Date());
		if (target.replace) {
			const block = this.#draft.blocks[target.position];
			let name = block.file;
			if (name.endsWith('.' + HelpDraft.Extension(file.type)) == false) {
				name = this.#draft.FileNameFor(file.name, file.type);
			}
			this.#draft.SetPendingImage(name, { blob: file, url: url, width: size.width, height: size.height });
			this.#draft.Update(target.position, { file: name, captured: today, crop: null });
		} else {
			const name = this.#draft.FileNameFor(file.name, file.type);
			this.#draft.SetPendingImage(name, { blob: file, url: url, width: size.width, height: size.height });
			this.#draft.Insert(target.position, { type: 'image', file: name, summary: '', captured: today, width: 100, size: 0, crop: null, caption: '' });
		}
		this.#editingImage = target.position;
		this.#editingText = -1;
		this.#imageTarget = null;
		this.#MarkDirty();
		await this.Refresh();
		const summary = this.#document.getElementById('ayuda-resumen-' + target.position);
		if (summary !== null) {
			summary.focus();
		}
	}

	#ImageSize(url) {
		return new Promise((resolve, reject) => {
			const image = new this.#window.Image();
			image.addEventListener('load', () => resolve({ width: image.naturalWidth, height: image.naturalHeight }));
			image.addEventListener('error', () => reject(new Error('El archivo elegido no es una imagen que el navegador pueda leer.')));
			image.src = url;
		});
	}

	static Today(now) {
		return now.getFullYear() + '-' + String(now.getMonth() + 1).padStart(2, '0') + '-' + String(now.getDate()).padStart(2, '0');
	}

	// ***** Artículo *****

	async Save() {
		// Sin esto se perdería lo escrito en un bloque que no se cerró con «Listo».
		if (this.#openText !== null) {
			await this.#ApplyText(this.#openText.position, this.#openText.textarea.value, this.#openText.editor);
		}
		const missing = this.#draft.ImagesWithoutSummary();
		if (missing.length > 0) {
			await this.#dialogs.Message('Falta el resumen de ' + missing.join(', ') + '. El resumen describe la captura y es su texto alternativo.');
			return;
		}
		const form = new this.#window.FormData();
		form.append('path', this.#data.path);
		form.append('document', this.#draft.ToJson());
		for (const [file, image] of this.#draft.PendingUploads()) {
			form.append('images[' + file + ']', image.blob, file);
		}
		let result = null;
		try {
			result = await this.#http.PostMultipart(this.#data.urls.save, form);
		} catch (error) {
			await this.#ShowServerMessage(error);
			return;
		}
		this.#draft.MarkSaved();
		this.#AllowLeaving();
		this.#Go(result.url);
	}

	async ToggleSource() {
		if (this.#showingSource) {
			this.#showingSource = false;
			this.#sourceButton.lastChild.textContent = 'Ver la fuente';
			await this.Refresh();
			return;
		}
		const result = await this.#Preview(this.#draft.blocks);
		if (result === null) {
			return;
		}
		this.#showingSource = true;
		this.#sourceButton.lastChild.textContent = 'Ver el artículo';
		this.#body.replaceChildren(Dom.Create(this.#document, 'pre', { class: 'ay-ayuda-fuente' }, result.source));
	}

	async Discard() {
		if (this.#draft.dirty) {
			const accepted = await this.#dialogs.Confirm('Se perderán los cambios que no se guardaron.', { title: 'Descartar los cambios', accept: 'Descartar' });
			if (accepted == false) {
				return;
			}
		}
		this.#AllowLeaving();
		this.#window.location.reload();
	}

	async CreateEntry() {
		const title = await this.#dialogs.Prompt({ title: 'Agregar un artículo', label: 'Título', singleLine: true, required: true, accept: 'Agregar', hint: 'Se agrega como borrador al final de este nivel; su nombre de archivo sale del título.' });
		if (title === null) {
			return;
		}
		await this.#Post(this.#data.urls.create, { parent: this.#ParentPath(), title: title });
	}

	async MoveEntry(after) {
		if (after == '-') {
			return;
		}
		await this.#Post(this.#data.urls.move, { path: this.#data.path, after: after });
	}

	async DeleteEntry() {
		const accepted = await this.#dialogs.Confirm('Se eliminarán el artículo y sus capturas. Se puede recuperar desde el repositorio.', { title: 'Eliminar el artículo', accept: 'Eliminar' });
		if (accepted == false) {
			return;
		}
		await this.#Post(this.#data.urls.delete, { path: this.#data.path });
	}

	async #Post(url, fields) {
		if (this.#draft.dirty) {
			await this.#dialogs.Message('Guarde o descarte los cambios del artículo antes de continuar.');
			return;
		}
		let result = null;
		try {
			result = await this.#http.PostForm(url, fields);
		} catch (error) {
			await this.#ShowServerMessage(error);
			return;
		}
		this.#Go(result.url);
	}

	#ParentPath() {
		if (this.#data.kind == 'module') {
			return this.#data.path;
		}
		return this.#data.path.substring(0, this.#data.path.lastIndexOf('/'));
	}

	#Go(url) {
		const target = new this.#window.URL(url, this.#window.location.href);
		if (target.pathname == this.#window.location.pathname) {
			this.#window.location.reload();
			return;
		}
		this.#window.location.assign(url);
	}
}
