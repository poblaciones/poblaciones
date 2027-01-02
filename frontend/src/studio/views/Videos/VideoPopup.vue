<template>
	<div>
		<invoker ref="invoker"></invoker>
		<youtube-popup ref="youtubePopup"></youtube-popup>
		<md-dialog v-if="video" class="mp-dialog-lg" :md-active.sync="activateEdit" :md-click-outside-to-close="false">
			<md-dialog-title>Video</md-dialog-title>
			<md-dialog-content>
				<!-- La clave hace que cada apertura empiece en la primera solapa y sin datos del video anterior. -->
				<md-tabs v-scrollable-tabs :key="editionNumber" :md-active-tab="activeTab" @md-changed="activeTab = $event" md-dynamic-height>
					<md-tab id="video-tab-general" md-label="General">
						<div class="md-layout md-gutter">
							<div class="md-layout-item md-size-100">
								<mp-simple-text label="Título" ref="inputCaption" :maxlength="200" v-model="video.Caption" />
							</div>
							<div class="md-layout-item md-size-50">
								<mp-select label="Tipo" :list="types" :modelKey="true" v-model="video.TypeId"></mp-select>
							</div>
							<div class="md-layout-item md-size-50">
								<mp-simple-text label="Fecha" type="date" helper="Fecha de publicación que se muestra y ordena" v-model="video.Date" />
							</div>
							<div class="md-layout-item md-size-100">
								<md-radio v-model="video.Status" class="md-primary" value="D">Borrador</md-radio>
								<md-radio v-model="video.Status" class="md-primary" value="P">Publicado</md-radio>
							</div>
							<div class="md-layout-item md-size-100">
								<mp-simple-text label="Dirección" :maxlength="120" v-model="video.Slug"
																helper="Parte final de /content/video/. Si queda vacía se arma con el título." />
							</div>
						</div>
					</md-tab>

					<md-tab id="video-tab-file" md-label="Archivo">
						<video-file-section ref="fileSection" :video="video" :types="types"
																@orientation-changed="isVertical = $event"></video-file-section>
						<mp-simple-text label="Video en YouTube" v-model="video.YoutubeId"
														helper="Identificador o dirección completa del video ya subido" />
					</md-tab>

					<md-tab id="video-tab-texts" md-label="Textos">
						<mp-simple-text label="Resumen" :multiline="true" :rows="2" v-model="video.Summary"
														helper="Texto breve para las tarjetas y los buscadores" />
						<mp-simple-text label="Descripción" :multiline="true" :rows="6" v-model="video.Description" />
						<mp-simple-text label="Créditos y referencias" :multiline="true" :rows="4" v-model="video.Credits"
														helper="Música, licencias, fotos y referencias" />
					</md-tab>

					<md-tab id="video-tab-relations" md-label="Temas y fuentes">
						<div class="md-subheading">Temas</div>
						<md-checkbox v-for="topic in topics" :key="topic.Id" v-model="video.TopicIds" :value="topic.Id" class="md-primary">
							{{ topic.Caption }}
						</md-checkbox>
						<div class="md-helper-text">El primero que se marca da el color.</div>
						<mp-select v-if="isVertical" label="Video largo del que deriva" :list="longVideos" :modelKey="true" :allowNull="true"
											 nullLabel="Ninguno" v-model="video.LongVideoId"></mp-select>
						<div v-if="isVertical && video.LongVideoKey" class="md-helper-text">
							El video largo «{{ video.LongVideoKey }}» todavía no está en el sitio. Se vincula cuando se lo importe.
						</div>
						<source-picker ref="sourcePicker"></source-picker>
					</md-tab>

					<md-tab id="video-tab-social" md-label="Redes">
						<social-texts v-if="video.Social" :social="video.Social" :video="video" :longVideo="longVideo"></social-texts>
					</md-tab>

					<!-- Un reel no lleva capítulos. -->
					<md-tab v-if="!isVertical" id="video-tab-chapters" md-label="Capítulos">
						<chapter-editor ref="chapterEditor" :chapters="video.Chapters" :durationSeconds="durationSeconds"></chapter-editor>
					</md-tab>
				</md-tabs>
			</md-dialog-content>
			<md-dialog-actions>
				<div v-if="video.Id" class="secondaryActions">
					<md-button @click="openHistory">Cambios anteriores</md-button>
					<md-button @click="openYoutube">Preparar para YouTube</md-button>
				</div>
				<md-button @click="close">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';
import VideoFileSection from './VideoFileSection';
import ChapterEditor from './ChapterEditor';
import SourcePicker from './SourcePicker';
import SocialTexts from './SocialTexts';
import YoutubePopup from './YoutubePopup';
import { uploadInChunks } from '../../classes/fileUpload';
import { completeSocial, hasAnyText } from '../../classes/socialTexts';

export default {
	name: 'VideoPopup',
	components: {
		VideoFileSection,
		ChapterEditor,
		SourcePicker,
		SocialTexts,
		YoutubePopup
	},
	props: {
		types: { type: Array, required: true },
		topics: { type: Array, required: true },
		videos: { type: Array, required: true }
	},
	data() {
		return {
			activateEdit: false,
			video: null,
			editionNumber: 0,
			// Sigue al archivo elegido, antes de guardarlo.
			isVertical: false,
			activeTab: 'video-tab-general'
		};
	},
	computed: {
		durationSeconds() {
			return Number(this.video.DurationSeconds || 0);
		},
		longVideo() {
			return this.videos.find((item) => item.Id === this.video.LongVideoId);
		},
		longVideos() {
			return this.videos.filter((item) => Number(item.IsVertical) !== 1 && item.Id !== this.video.Id);
		}
	},
	methods: {
		show(video) {
			var loc = this;
			this.video = f.clone(video);
			if (this.video.YoutubeId === null) {
				this.video.YoutubeId = '';
			}
			this.hadSocialTexts = Boolean(video.Social);
			this.video.Social = completeSocial(video.Social);
			this.editionNumber++;
			this.isVertical = Number(video.IsVertical) === 1;
			this.activeTab = 'video-tab-general';
			this.activateEdit = true;
			this.$nextTick(function () {
				loc.$nextTick(function () {
					loc.$refs.sourcePicker.load(loc.video.Sources);
				});
			});
		},
		close() {
			if (this.$refs.fileSection) {
				this.$refs.fileSection.reset();
			}
			this.activateEdit = false;
		},
		collect() {
			const data = f.clone(this.video);
			data.Sources = this.$refs.sourcePicker.selected();
			if (this.isVertical) {
				data.Chapters = [];
			} else {
				data.Chapters = this.$refs.chapterEditor.validChapters();
			}
			if (!this.hadSocialTexts && !hasAnyText(data.Social)) {
				data.Social = null;
			}
			return data;
		},
		validate() {
			if (this.video.Caption.trim() === '') {
				this.activeTab = 'video-tab-general';
				alert('Debe indicar un valor para \'Título\'.');
				return false;
			}
			if (!this.isVertical && this.$refs.chapterEditor.hasIncompleteRows()) {
				this.activeTab = 'video-tab-chapters';
				alert('Hay capítulos sin título o con un tiempo que no se entiende.');
				return false;
			}
			if (this.$refs.fileSection.isWaitingForConversion()) {
				this.activeTab = 'video-tab-file';
				alert('Eligió un archivo que todavía no se convirtió. Conviértalo o vuelva a abrir el video.');
				return false;
			}
			return true;
		},
		save() {
			var loc = this;
			if (!this.validate()) {
				return;
			}
			const data = this.collect();
			const upload = this.$refs.fileSection.pendingUpload();
			const saveAll = function () {
				return loc.saveVideoAndFiles(data, upload);
			};
			this.$refs.invoker.doSave(window.Db, saveAll).then(function () {
				loc.close();
				loc.$emit('completed');
			});
		},
		async saveVideoAndFiles(data, upload) {
			const hasFiles = upload.video !== null || upload.cover !== null;
			const wantedStatus = data.Status;
			// Solo se publica un video con archivo y carátula: si todavía faltan, se guarda primero como borrador.
			const publishesAfterUpload = hasFiles && wantedStatus === 'P' && !(data.File && data.Cover);
			if (publishesAfterUpload) {
				data.Status = 'D';
			}
			const saved = await window.Db.UpdateVideo(data);
			// Si la subida falla, el próximo «Guardar» debe modificar este video y no crear otro.
			this.video.Id = saved.Id;
			this.video.Slug = saved.Slug;
			if (!hasFiles) {
				return;
			}
			var bucketId = null;
			var metadata = {};
			if (upload.video !== null) {
				bucketId = await uploadInChunks(upload.video.blob);
				metadata = upload.video.metadata;
			}
			await window.Db.CompleteUpload(saved.Id, bucketId, upload.cover, metadata);
			if (publishesAfterUpload) {
				data.Id = saved.Id;
				data.Slug = saved.Slug;
				data.Status = wantedStatus;
				await window.Db.UpdateVideo(data);
			}
		},
		openHistory() {
			this.$emit('history', this.video.Id);
		},
		openYoutube() {
			const data = this.collect();
			const topicNames = [];
			for (const topic of this.topics) {
				if (this.video.TopicIds.includes(topic.Id)) {
					topicNames.push(topic.Caption);
				}
			}
			this.$refs.youtubePopup.show(data, topicNames, this.longVideo);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.secondaryActions {
		margin-right: auto;
	}
</style>
