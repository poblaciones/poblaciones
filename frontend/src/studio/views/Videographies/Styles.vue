<template>
	<div>
		<invoker ref="invoker"></invoker>
		<div v-for="group in groups" :key="group.Kind" class="group">
			<div class="md-subheading">{{ groupCaption(group.Kind) }}</div>
			<div class="options">
				<div v-for="style in group.Styles" :key="style.Id" class="option">
					<md-button v-if="group.Kind === 'musica'" class="md-icon-button md-raised"
										 :title="playTitle(style.Key)" @click="toggleMusic(style.Key)">
						<md-icon>{{ playIcon(style.Key) }}</md-icon>
					</md-button>
					<style-preview v-else :kind="group.Kind" :styleKey="style.Key"></style-preview>
					<md-switch class="md-primary" :model="Boolean(Number(style.IsEnabled))" @change="setEnabled(style, $event)">
						{{ caption(style.Key) }}
					</md-switch>
				</div>
			</div>
		</div>
	</div>
</template>

<script>
import { STYLE_GROUP_CAPTIONS, styleCaption, orderedStyleGroups } from '@/studio/classes/videographyTexts';
import { musicAddress } from '@/content/classes/videography';
import StylePreview from './StylePreview';

export default {
	name: 'Styles',
	components: { StylePreview },
	data() {
		return { styles: [], playing: null };
	},
	computed: {
		groups() {
			return orderedStyleGroups(this.styles);
		}
	},
	mounted() {
		this.loadData();
	},
	beforeDestroy() {
		this.stopMusic();
	},
	methods: {
		groupCaption(kind) {
			return STYLE_GROUP_CAPTIONS[kind];
		},
		caption(key) {
			return styleCaption(key);
		},
		playIcon(key) {
			if (this.playing === key) {
				return 'stop';
			}
			return 'play_arrow';
		},
		playTitle(key) {
			if (this.playing === key) {
				return 'Detener';
			}
			return 'Escuchar';
		},
		toggleMusic(key) {
			const wasPlaying = this.playing === key;
			this.stopMusic();
			if (!wasPlaying) {
				this.audio = new Audio(musicAddress(key, window.host));
				this.audio.onended = () => {
					this.playing = null;
				};
				this.audio.play();
				this.playing = key;
			}
		},
		stopMusic() {
			if (this.audio) {
				this.audio.pause();
				this.audio = null;
			}
			this.playing = null;
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo estilos', window.Db, window.Db.GetVideographyTemplates).then(function (result) {
				loc.styles = result.Styles;
			});
		},
		setEnabled(style, isEnabled) {
			var loc = this;
			const change = { id: style.Id, enabled: isEnabled };
			// Si el cambio se rechaza, la lista vuelve a mostrar el estado guardado.
			this.$refs.invoker.doSave(window.Db, window.Db.SetVideographyStyleEnabled, change).finally(function () {
				loc.loadData();
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.group {
		margin-bottom: 24px;
	}

	.options {
		display: flex;
		flex-wrap: wrap;
		gap: 20px;
		align-items: flex-start;
	}

	.option {
		display: flex;
		flex-direction: column;
		align-items: center;
		min-width: 150px;
	}
</style>
