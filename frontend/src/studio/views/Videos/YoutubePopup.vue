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
		</md-dialog-content>
		<md-dialog-actions>
			<md-button @click="activateDialog = false">Cerrar</md-button>
		</md-dialog-actions>
	</md-dialog>
</template>

<script>
import { youtubeDescription } from '../../classes/youtube';

export default {
	name: 'YoutubePopup',
	data() {
		return {
			activateDialog: false,
			title: '',
			description: '',
			tags: ''
		};
	},
	methods: {
		show(video, topicNames, longVideo) {
			var loc = this;
			window.Db.GetLinks().then(function (links) {
				const socialLinks = links.filter(function (link) { return link.Block === 'footer_social'; });
				loc.title = video.Caption;
				loc.description = youtubeDescription(video, socialLinks, longVideo, window.mainHost);
				loc.tags = ['Poblaciones'].concat(topicNames).join(', ');
				loc.activateDialog = true;
			});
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
