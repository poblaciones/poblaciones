<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="page" class="mp-dialog-lg" :md-active.sync="activateEdit" :md-click-outside-to-close="false">
			<md-dialog-title>
				<template v-if="isNews">Novedad</template>
				<template v-else>Página de texto</template>
			</md-dialog-title>
			<md-dialog-content>
				<div class="md-layout md-gutter">
					<div class="md-layout-item md-size-70">
						<mp-simple-text label="Título" ref="inputCaption" :maxlength="200" v-model="page.Caption" />
					</div>
					<div class="md-layout-item md-size-30">
						<mp-simple-text label="Fecha" type="date" v-model="page.Date" />
					</div>
					<div class="md-layout-item md-size-100">
						<md-radio v-model="page.Status" class="md-primary" value="D">Borrador</md-radio>
						<md-radio v-model="page.Status" class="md-primary" value="P">Publicada</md-radio>
						<a v-if="publicAddress" :href="publicAddress" target="_blank" class="viewLink">Ver en el sitio</a>
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Dirección" :maxlength="120" v-model="page.Slug"
														helper="Si queda vacía se arma con el título. Si cambia en algo publicado, la anterior redirige a la nueva." />
					</div>
					<template v-if="isNews">
						<div class="md-layout-item md-size-100">
							<mp-simple-text label="Copete" :multiline="true" :rows="2" v-model="page.Summary" />
						</div>
						<div class="md-layout-item md-size-100">
							<img v-if="currentImage" :src="currentImage" class="pageImage" alt="" />
							<mp-image-upload :key="editionNumber" label="Imagen (JPG o PNG)" :showPreview="false" @changed="onImageChanged" />
							<md-button v-if="currentImage" @click="removeImage">Quitar la imagen</md-button>
						</div>
						<div class="md-layout-item md-size-100">
							<mp-simple-text label="Descripción de la imagen" :maxlength="255" v-model="page.ImageDescription"
															helper="Para quienes no pueden verla" />
						</div>
						<div class="md-layout-item md-size-100">
							<source-picker ref="sourcePicker" :maximum="1"></source-picker>
						</div>
					</template>
					<div class="md-layout-item md-size-100">
						<studio-rich-area :key="editionNumber" v-model="page.Body"></studio-rich-area>
					</div>
				</div>
			</md-dialog-content>
			<md-dialog-actions>
				<div v-if="page.Id" class="secondaryActions">
					<md-button @click="openHistory">Cambios anteriores</md-button>
				</div>
				<md-button @click="openPreview">Vista previa</md-button>
				<md-button @click="close">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';
import { PREVIEW_REQUEST, PREVIEW_CONTENT } from '@/common/previewMessages';
import { today } from '../../classes/fileReading';
import SourcePicker from '../Videos/SourcePicker';
import StudioRichArea from '../../components/StudioRichArea';

export default {
	name: 'PagePopup',
	components: {
		SourcePicker,
		StudioRichArea
	},
	data() {
		return {
			activateEdit: false,
			page: null,
			newImage: null,
			isImageRemoved: false,
			editionNumber: 0
		};
	},
	computed: {
		isNews() {
			return this.page.Type === 'N';
		},
		currentImage() {
			if (this.newImage) {
				return this.newImage;
			}
			if (this.page.Image && !this.isImageRemoved) {
				var base = this.page.MediaUrl;
				if (base.indexOf('/') === 0) {
					base = window.host + base;
				}
				return base + '/' + this.page.Image;
			}
			return null;
		},
		publicAddress() {
			if (!this.page.Id || this.page.Status !== 'P') {
				return null;
			}
			if (this.isNews) {
				return window.mainHost + '/content/novedades/' + this.page.Slug;
			}
			return window.mainHost + '/content/' + this.page.Slug;
		}
	},
	created() {
		this.previewWindow = null;
		window.addEventListener('message', this.sendPreview);
	},
	beforeDestroy() {
		window.removeEventListener('message', this.sendPreview);
	},
	methods: {
		openPreview() {
			this.previewWindow = window.open(window.location.origin + '/content/vista-previa', 'ct-preview');
		},
		sendPreview(event) {
			const isFromPreview = event.origin === window.location.origin && event.source === this.previewWindow;
			if (isFromPreview && event.data && event.data.type === PREVIEW_REQUEST) {
				event.source.postMessage({ type: PREVIEW_CONTENT, page: this.previewContent() }, window.location.origin);
			}
		},
		previewContent() {
			let date = today();
			if (this.isNews) {
				this.applySource();
				date = this.page.Date;
			}
			return {
				isNews: this.isNews,
				caption: this.page.Caption,
				date: date,
				body: this.page.Body,
				imageAddress: this.currentImage,
				imageDescription: this.page.ImageDescription,
				workId: this.page.WorkId
			};
		},
		show(page) {
			var loc = this;
			this.page = f.clone(page);
			if (this.page.Date) {
				this.page.Date = this.page.Date.substring(0, 10);
			}
			this.newImage = null;
			this.isImageRemoved = false;
			this.editionNumber++;
			this.activateEdit = true;
			this.$nextTick(function () {
				loc.$nextTick(function () {
					loc.loadSource();
				});
			});
		},
		loadSource() {
			if (!this.isNews) {
				return;
			}
			const sources = [];
			if (this.page.WorkId) {
				sources.push({ WorkId: this.page.WorkId, Caption: this.page.SourceCaption });
			} else if (this.page.BoundaryId) {
				sources.push({ BoundaryId: this.page.BoundaryId, Caption: this.page.SourceCaption });
			}
			this.$refs.sourcePicker.load(sources);
		},
		close() {
			this.activateEdit = false;
		},
		onImageChanged(dataUrl) {
			this.newImage = dataUrl;
			this.isImageRemoved = false;
		},
		removeImage() {
			this.newImage = null;
			this.isImageRemoved = true;
		},
		applySource() {
			this.page.WorkId = null;
			this.page.BoundaryId = null;
			const sources = this.$refs.sourcePicker.selected();
			if (sources.length > 0) {
				const last = sources[sources.length - 1];
				this.page.WorkId = last.WorkId;
				this.page.BoundaryId = last.BoundaryId;
			}
		},
		save() {
			var loc = this;
			if (this.page.Caption.trim() === '') {
				alert('Debe indicar un valor para \'Título\'.');
				return;
			}
			if (this.isNews) {
				this.applySource();
			}
			const data = f.clone(this.page);
			delete data.MediaUrl;
			delete data.SourceCaption;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdatePage, data, this.newImage || '', this.isImageRemoved).then(function () {
				loc.close();
				loc.$emit('completed');
			});
		},
		openHistory() {
			this.$emit('history', this.page.Id);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.secondaryActions {
		margin-right: auto;
	}

	.viewLink {
		margin-left: 24px;
	}

	.pageImage {
		max-width: 100%;
		max-height: 200px;
		display: block;
	}
</style>
