<template>
	<md-dialog class="mp-dialog-md" :md-active.sync="activateDialog" :md-click-outside-to-close="true">
		<md-dialog-title>Preparar para YouTube</md-dialog-title>
		<md-dialog-content>
			<p>Suba el archivo original a YouTube, pegue estos textos y copie en el video el identificador que asigne.</p>
			<div class="fieldHeader">
				<span class="md-subheading">Título</span>
				<mp-copy :text="title"></mp-copy>
			</div>
			<div class="text">{{ title }}</div>
			<div class="fieldHeader">
				<span class="md-subheading">Descripción</span>
				<mp-copy :text="description"></mp-copy>
			</div>
			<div class="text">{{ description }}</div>
			<div class="fieldHeader">
				<span class="md-subheading">Etiquetas</span>
				<mp-copy :text="tags"></mp-copy>
			</div>
			<div class="text">{{ tags }}</div>
			<p v-if="subtitles">
				<md-button class="md-raised" @click="downloadSubtitles"><md-icon>subtitles</md-icon> Descargar los subtítulos</md-button>
			</p>
		</md-dialog-content>
		<md-dialog-actions>
			<md-button @click="activateDialog = false">Cerrar</md-button>
			<md-button class="md-primary" @click="copyAndOpen">Copiar la descripción y abrir YouTube</md-button>
		</md-dialog-actions>
	</md-dialog>
</template>

<script>
import { youtubeTexts } from '../../classes/youtube';
import { publishingAddress } from '../../classes/socialTexts';
import { downloadBlob } from '../../classes/fileReading';

export default {
	name: 'YoutubePopup',
	data() {
		return {
			activateDialog: false,
			title: '',
			description: '',
			tags: '',
			subtitles: null,
			fileName: ''
		};
	},
	methods: {
		show(video, topicNames, longVideo) {
			var loc = this;
			window.Db.GetLinks().then(function (links) {
				const socialLinks = links.filter(function (link) { return link.Block === 'footer_social'; });
				const texts = youtubeTexts(video, topicNames, socialLinks, longVideo, window.mainHost);
				loc.title = texts.title;
				loc.description = texts.description;
				loc.tags = texts.tags.join(', ');
				loc.subtitles = video.Subtitles;
				loc.fileName = video.Slug;
				loc.activateDialog = true;
			});
		},
		copyAndOpen() {
			this.$clipboard(this.description);
			window.open(publishingAddress('youtube', this.description), '_blank');
		},
		downloadSubtitles() {
			downloadBlob(new Blob([this.subtitles], { type: 'application/x-subrip' }), this.fileName + '.srt');
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.fieldHeader {
		display: flex;
		align-items: center;
		gap: 8px;
		margin-top: 12px;
	}

	.text {
		white-space: pre-wrap;
		overflow-wrap: break-word;
		background: #f5f5f5;
		padding: 8px;
		max-height: 260px;
		overflow: auto;
	}
</style>
