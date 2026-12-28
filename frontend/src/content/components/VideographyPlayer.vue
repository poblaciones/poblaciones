<template>
	<div class="ct-videography-player">
		<div ref="stage" class="ct-videography-stage" :style="stageStyle"></div>
		<p v-if="message" class="ct-viewer-message">{{ message }}</p>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { markSeen, isSoundMuted, saveSoundPreference } from '../classes/seen';
import { loadPlayer, musicAddress, voiceFolder, videographyKey } from '../classes/videography';
import { recordUsage } from '@/common/framework/usageEvents';

export default {
	name: 'VideographyPlayer',
	props: {
		videography: { type: Object, required: true }
	},
	data() {
		return { message: 'Cargando…' };
	},
	computed: {
		stageStyle() {
			return { background: this.videography.estilo.fondo };
		}
	},
	mounted() {
		this.reported = {};
		Promise.all([loadPlayer(), Api.getVideographyScript(this.videography.PlaceId, this.videography.Topic, this.videography.Hash)])
			.then(([player, response]) => {
				if (response.Script === null) {
					this.message = 'No hay datos suficientes para esta videografía.';
					return null;
				}
				return this.loadVoice(player, response).then((narration) => {
					this.player = player;
					this.script = response.Script;
					this.narration = narration;
					this.play();
				});
			}).catch((error) => {
				this.message = 'No fue posible cargar la videografía.';
				throw error;
			});
	},
	beforeDestroy() {
		this.isClosed = true;
		this.stop();
	},
	methods: {
		loadVoice(player, response) {
			if (!response.VoiceIndexVersion) {
				return Promise.resolve(undefined);
			}
			return player.cargarLocucion(response.Script, voiceFolder(), response.VoiceIndexVersion);
		},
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
			this.message = '';
			markSeen(videographyKey(this.videography));
			this.report('play');
			let sceneCount = 0;
			this.player.montar(this.$refs.stage, this.script, {
				musica: musicAddress(this.script.estilo.musica),
				locucion: this.narration,
				comenzar: true,
				sonido: !isSoundMuted(),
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
					// Se repite hasta que se pasa a otra.
					this.stop();
					this.play();
				}
			});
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
