<template>
	<div class="ct-videography-player">
		<div ref="stage" class="ct-videography-stage" :style="stageStyle"></div>
		<VideographyCover v-if="!hasStarted" :videography="videography" />
		<DataLoading v-if="isLoading && active" class="ct-viewer-message" />
		<p v-if="message" class="ct-viewer-message">{{ message }}</p>
		<ReelControls v-if="isReady" :is-paused="isPaused && active" :is-muted="isMuted" :offers-sound="isForcedMute && isMuted"
			:progress="progress" @toggle="pressScene" @toggle-sound="toggleSound" @seek="seek" />
	</div>
</template>

<script>
import { markSeen, isSoundMuted, saveSoundPreference } from '../classes/seen';
import { loadVideography, musicAddress, videographyKey } from '../classes/videography';
import { releasePlayback, takePlayback } from '../classes/playback';
import { recordUsage } from '@/common/framework/usageEvents';
import DataLoading from './DataLoading.vue';
import ReelControls from './ReelControls.vue';
import VideographyCover from './VideographyCover.vue';

export default {
	name: 'VideographyPlayer',
	components: { DataLoading, ReelControls, VideographyCover },
	props: {
		videography: { type: Object, required: true },
		// Inactiva queda preparada, con su carátula a la vista, para empezar en cuanto se active.
		active: { type: Boolean, default: true },
		// Los navegadores no dejan empezar con sonido sin un clic previo.
		startsMuted: { type: Boolean, default: false },
		loop: { type: Boolean, default: true }
	},
	data() {
		return { isLoading: true, isReady: false, hasStarted: false, isPaused: false, isMuted: false, isForcedMute: false, progress: 0, message: '' };
	},
	computed: {
		stageStyle() {
			return { background: this.videography.estilo.fondo };
		}
	},
	watch: {
		active(isActive) {
			if (isActive) {
				this.start();
			} else {
				this.rewind();
			}
		}
	},
	mounted() {
		this.reported = {};
		loadVideography(this.videography).then(({ player, script, narration }) => {
			if (script === null) {
				this.message = 'No hay datos suficientes para esta videografía.';
			} else if (!this.isClosed) {
				this.player = player;
				this.mount(script, narration);
			}
		}).catch((error) => {
			this.message = 'No fue posible cargar la videografía.';
			throw error;
		}).finally(() => {
			this.isLoading = false;
		});
	},
	beforeDestroy() {
		// La carga puede terminar después de haber pasado a otra o cerrado el visor.
		this.isClosed = true;
		releasePlayback(this);
		if (this.player) {
			this.player.desmontar(this.$refs.stage);
		}
	},
	methods: {
		mount(script, narration) {
			let sceneCount = 0;
			this.isMuted = true;
			this.player.montar(this.$refs.stage, script, {
				musica: musicAddress(script.estilo.musica),
				locucion: narration,
				controles: false,
				repetir: this.loop,
				alMontar: (controls) => {
					sceneCount = controls.escenas.length;
					this.total = controls.total;
					this.controls = controls;
					this.isReady = true;
					if (this.active) {
						this.start();
					}
				},
				alCambiarLaMarcha: this.onRunningChange,
				alAvanzar: (fraction) => {
					this.progress = fraction;
				},
				alCambiarDeEscena: (scene) => {
					if (this.hasStarted && sceneCount > 0 && scene >= sceneCount / 2) {
						this.report('half');
					}
				},
				alTerminar: () => {
					this.hasEnded = !this.loop;
					this.report('end');
				}
			});
		},
		start() {
			if (this.isReady) {
				this.isForcedMute = this.startsMuted || !hasUserActivation();
				this.setMuted(this.isForcedMute || isSoundMuted());
				this.hasStarted = true;
				this.isPaused = false;
				this.controls.reproducir();
			}
		},
		rewind() {
			if (this.isReady) {
				this.controls.pausar();
				this.controls.irA(0);
				this.hasStarted = false;
			}
		},
		/** Donde se reproduce en miniatura, la página puede pedir que el clic la lleve al primer plano. */
		pressScene() {
			if (this.isPaused) {
				this.resume();
			} else if (this.$listeners['scene-click']) {
				this.$emit('scene-click');
			} else {
				this.controls.pausar();
			}
		},
		resume() {
			if (this.hasEnded) {
				this.hasEnded = false;
				this.controls.irA(0);
			}
			this.controls.reproducir();
		},
		seek(fraction) {
			this.hasEnded = false;
			// No se llega al último cuadro: al arrastrar, la pieza no se da por terminada.
			this.controls.irA(Math.min(fraction * this.total, this.total - 2));
		},
		setMuted(isMuted) {
			this.isMuted = isMuted;
			this.controls.sonar(!isMuted);
		},
		toggleSound() {
			this.isForcedMute = false;
			this.setMuted(!this.isMuted);
			saveSoundPreference(this.isMuted);
		},
		onRunningChange(isRunning) {
			this.isPaused = !isRunning;
			if (isRunning) {
				takePlayback(this, () => this.controls.pausar());
				markSeen(videographyKey(this.videography));
				this.report('play');
			} else {
				releasePlayback(this);
			}
		},
		report(event) {
			if (!this.reported[event]) {
				this.reported[event] = true;
				recordUsage({ t: 'videography', place: this.videography.PlaceId, topic: this.videography.Topic, event: event });
			}
		}
	}
};

/** Sin un toque previo en la página el sonido no suena. Los navegadores que no lo informan se tratan como si lo hubiera habido. */
function hasUserActivation() {
	return !navigator.userActivation || navigator.userActivation.hasBeenActive;
}
</script>
