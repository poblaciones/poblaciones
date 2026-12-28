<template>
	<div>
		<md-button class="md-dense" @click="$refs.imageInput.click()">
			<md-icon>image</md-icon>
			Insertar imagen
		</md-button>
		<input ref="imageInput" type="file" accept="image/png,image/jpeg" class="hiddenInput" @change="onImageSelected" />
		<ckeditor :editor="editor" v-model="localValue" :config="config" @ready="onReady"></ckeditor>
	</div>
</template>

<script>
// Editor de artículos: a diferencia de MpRichArea, admite títulos, enlaces e imágenes.
import CKEditor from '@ckeditor/ckeditor5-vue2';
import ClassicEditor from '@ckeditor/ckeditor5-build-classic';
import '@ckeditor/ckeditor5-build-classic/build/translations/es';
import { readAsDataUrl } from '../classes/fileReading';

export default {
	name: 'StudioRichArea',
	components: {
		ckeditor: CKEditor.component
	},
	props: {
		value: {}
	},
	data() {
		return {
			editor: ClassicEditor,
			editorInstance: null,
			localValue: this.value || '',
			config: {
				toolbar: ['heading', '|', 'bold', 'italic', 'link', '|', 'bulletedList', 'numberedList', 'blockQuote', '|', 'undo', 'redo'],
				language: 'es'
			}
		};
	},
	watch: {
		value() {
			const value = this.value || '';
			if (value !== this.localValue) {
				this.localValue = value;
			}
		},
		localValue() {
			this.$emit('input', this.localValue);
		}
	},
	methods: {
		onReady(editor) {
			this.editorInstance = editor;
			// Las imágenes pegadas o arrastradas se suben igual que las elegidas con el botón.
			editor.plugins.get('FileRepository').createUploadAdapter = function (loader) {
				return {
					upload: async function () {
						const file = await loader.file;
						const result = await window.Db.UploadPageImage(await readAsDataUrl(file), file.name);
						return { default: result.Url };
					},
					abort: function () {}
				};
			};
		},
		async onImageSelected(event) {
			const file = event.target.files[0];
			event.target.value = '';
			if (!file) {
				return;
			}
			const result = await window.Db.UploadPageImage(await readAsDataUrl(file), file.name);
			this.editorInstance.execute('insertImage', { source: result.Url });
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" >
	.ck-editor__editable {
		min-height: 260px;
		max-height: 500px;
	}

	.ck-body-wrapper {
		// Los paneles del editor quedan por encima del diálogo.
		position: relative;
		z-index: 100;
	}

	.ck.ck-balloon-panel.ck-powered-by-balloon {
		display: none !important;
	}
</style>

<style rel="stylesheet/scss" lang="scss" scoped>
	.hiddenInput {
		display: none;
	}
</style>
