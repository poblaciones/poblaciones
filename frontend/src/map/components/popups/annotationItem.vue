<template>
	<Modal :title="title" ref="dialog" @ok="onSave" @cancel="onCancel" :clickOutsideToClose="false"
				 :showCancel="true" :showOk="true" okText="Guardar" :maxWidth="520" :backgroundColor="backgroundColor">
		<div v-if="element">
			<div class="fld">
				<label class="fld-label" for="annotationTitle">Título</label>
				<div class="fld-value">
					<input id="annotationTitle" type="text" ref="description" v-model="element.Description" maxlength="120" @keydown.enter.prevent="onSave">
					<div v-if="titleMissing" class="annError" role="alert">El título es obligatorio.</div>
				</div>
			</div>
			<div v-if="showComment" class="fld">
				<label class="fld-label" for="annotationComment">{{ commentLabel }}</label>
				<div class="fld-value">
					<textarea id="annotationComment" rows="4" v-model="element.DescriptionLong" @keydown.enter="commentEnter"></textarea>
				</div>
			</div>
			<div v-if="isNew" class="fld">
				<label class="fld-label" for="annotationList">Ubicación</label>
				<div class="fld-value">
					<select id="annotationList" v-model="selectedList" @change="listChanged">
						<option v-for="item in listOptions" :key="item.Value" :value="item.Value">{{ item.Caption }}</option>
					</select>
					<div v-if="noListAvailable" class="annError" role="alert">Ninguna lista propia admite este tipo de elemento. Para guardarlo, crear una lista nueva.</div>
				</div>
			</div>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';
	import AnnotationTypes from '@/map/classes/AnnotationTypes';

	const NEW_LIST = 'NEW';

	// Alta y edición de un elemento anotado. Solo ofrece las listas con permiso de edición que admiten su tipo.
	export default {
		name: 'annotationItemPopup',
		props: [
			'backgroundColor'
		],
		components: {
			Modal
		},
		data() {
			return {
				element: {},
				sourceElement: {},
				lists: null,
				title: 'Agregar',
				creating: true,
				selectedList: null,
				titleMissing: false,
				closePromise: null,
				requestNewList: null
			};
		},
		computed: {
			isNew() {
				return this.creating;
			},
			isView() {
				return this.element.Type === AnnotationTypes.VIEW;
			},
			commentLabel() {
				if (this.isView) {
					return 'Descripción';
				}
				return 'Comentario';
			},
			listOptions() {
				if (!this.lists) {
					return [];
				}
				var options = this.lists.Editable(this.element.Type).map(function (list) {
					return { Value: list.Id, Caption: list.Name };
				});
				options.push({ Value: NEW_LIST, Caption: '+ Nueva lista' });
				return options;
			},
			// El texto de un comentario ya guardado se modifica por bloques, desde la ficha.
			showComment() {
				if (this.isNew || this.lists === null) {
					return true;
				}
				return this.element.Type !== 'COMMENT';
			},
			noListAvailable() {
				return this.listOptions.length === 1;
			}
		},
		methods: {
			// element: Id, Type, Description (título), DescriptionLong (comentario) y AnnotationId (lista).
			// lists es null al editar un elemento recibido. requestNewList devuelve la lista creada, o null si se canceló.
			// La promesa se resuelve solo al guardar.
			show(element, lists, requestNewList) {
				var loc = this;
				this.creating = !element.Id || String(element.Id).startsWith('temp-');
				this.title = this.titleFor(element);
				this.sourceElement = element;
				this.element = JSON.parse(JSON.stringify(element));
				this.lists = lists;
				this.requestNewList = requestNewList;
				this.titleMissing = false;
				this.selectedList = this.resolveInitialList();
				this.$refs.dialog.show();
				setTimeout(function () {
					loc.$refs.description.focus();
					loc.$refs.description.select();
				}, 100);
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			titleFor(element) {
				if (this.creating === false) {
					return 'Editar';
				}
				if (element.Type === AnnotationTypes.VIEW) {
					return 'Guardar vista';
				}
				return 'Agregar';
			},
			resolveInitialList() {
				if (!this.lists) {
					return null;
				}
				if (this.element.AnnotationId) {
					return this.element.AnnotationId;
				}
				var list = this.lists.ListForNewItem(this.element.Type);
				if (list === null) {
					return NEW_LIST;
				}
				return list.Id;
			},
			// En una vista, que lleva una descripción breve, Enter guarda y Mayús+Enter agrega una línea.
			// En los demás tipos Enter agrega una línea y Ctrl+Enter guarda.
			commentEnter(event) {
				var saves = event.ctrlKey || event.metaKey;
				if (this.isView) {
					saves = !event.shiftKey;
				}
				if (saves) {
					event.preventDefault();
					this.onSave();
				}
			},
			listChanged() {
				if (this.selectedList !== NEW_LIST) {
					return;
				}
				var loc = this;
				var previous = this.lists.ListForNewItem(this.element.Type);
				this.selectedList = null;
				if (previous !== null) {
					this.selectedList = previous.Id;
				}
				if (!this.requestNewList) {
					return;
				}
				this.requestNewList().then(function (created) {
					if (created) {
						loc.lists.Add(created);
						loc.selectedList = created.Id;
					}
				});
			},
			onSave() {
				if (this.element.Description.trim() === '') {
					this.titleMissing = true;
					return;
				}
				if (this.lists && (this.selectedList === null || this.selectedList === NEW_LIST)) {
					return;
				}
				this.sourceElement.Description = this.element.Description.trim();
				this.sourceElement.DescriptionLong = this.element.DescriptionLong;
				if (this.lists) {
					this.sourceElement.AnnotationId = this.selectedList;
					this.lists.Activate(this.selectedList);
				}
				this.closePromise(this.sourceElement);
				this.$refs.dialog.close();
			},
			onCancel() {
				this.closePromise(null);
				this.$refs.dialog.close();
			}
		}
	};
</script>

<style scoped>
	.fld-value input,
	.fld-value textarea,
	.fld-value select {
		box-sizing: border-box;
		width: 100%;
		padding: 6px 10px;
		border: 1px solid var(--mp-outline);
		border-radius: var(--mp-radius-md);
		font: inherit;
	}
	.fld-value textarea {
		resize: vertical;
	}
	.annError {
		margin-top: 4px;
		color: #a3302a;
		font-size: 12px;
	}
</style>
