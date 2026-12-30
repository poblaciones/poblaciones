<template>
	<div class="ct-videography-player">
		<div ref="stage" class="ct-videography-stage" :style="stageStyle"></div>
		<DataLoading v-if="isLoading" class="ct-viewer-message" />
		<p v-if="message" class="ct-viewer-message">{{ message }}</p>
	</div>
</template>

<script>
import { markSeen, isSoundMuted, saveSoundPreference } from '../classes/seen';
import { loadVideography, musicAddress, videographyKey } from '../classes/videography';
import { recordUsage } from '@/common/framework/usageEvents';
import DataLoading from './DataLoading.vue';

export default {
	name: 'VideographyPlayer',
	components: { DataLoading },
	props: {
		videography: { type: Object, required: true },
		// Los navegadores no dejan empezar con sonido sin un clic previo.
		startsMuted: { type: Boolean, default: false },
		loop: { type: Boolean, default: true }
	},
	data() {
		return { isLoading: true, message: '' };
	},
	computed: {
		stageStyle() {
			return { background: this.videography.estilo.fondo };
		}
	},
	mounted() {
		this.reported = {};
		loadVideography(this.videography).then(({ player, script, narration }) => {
			if (script === null) {
				this.isLoading = false;
				this.message = 'No hay datos suficientes para esta videografía.';
			} else {
				this.player = player;
				this.script = script;
				this.narration = narration;
				this.play();
			}
		}).catch((error) => {
			this.isLoading = false;
			this.message = 'No fue posible cargar la videografía.';
			throw error;
		});
	},
	beforeDestroy() {
		this.isClosed = true;
		this.stop();
	},
	methods: {
		stop() {
			if (this.player) {
				this.player.desmontar(this.$refs.stage);
			}
		},
		play() {
			// Mientras se cargaba se pudo haber pasado a otra o cerrado el visor.
			if (this.isClosed) {
				return;
			}
			this.isLoading = false;
			markSeen(videographyKey(this.videography));
			this.report('play');
			let sceneCount = 0;
			const isSoundOn = !this.startsMuted && !isSoundMuted();
			const options = {
				musica: musicAddress(this.script.estilo.musica),
				locucion: this.narration,
				comenzar: true,
				sonido: isSoundOn,
				alCambiarElSonido: (isOn) => saveSoundPreference(!isOn),
				alMontar: (controls) => {
					sceneCount = controls.escenas.length;
				},
				alCambiarDeEscena: (scene) => {
					if (sceneCount > 0 && scene >= sceneCount / 2) {
						this.report('half');
					}
				},
				alTerminar: () => {
					this.report('end');
					// En el visor se repite hasta que se pasa a otra.
					if (this.loop) {
						this.stop();
						this.play();
					}
				}
			};
			if (this.$listeners['scene-click']) {
				options.alPulsarLaEscena = () => this.$emit('scene-click');
			}
			this.player.montar(this.$refs.stage, this.script, options);
		},
		report(event) {
			if (!this.reported[event]) {
				this.reported[event] = true;
				recordUsage({ t: 'videography', place: this.videography.PlaceId, topic: this.videography.Topic, event: event });
			}
		}
	}
};
</script>
