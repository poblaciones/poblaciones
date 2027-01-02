<template>
	<div class="ct-reel-controls">
		<button type="button" class="ct-reel-surface" :aria-label="playCaption" @click="$emit('toggle')">
			<span v-if="isPaused" class="ct-reel-play" aria-hidden="true">
				<svg viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z" /></svg>
			</span>
		</button>
		<button type="button" class="ct-reel-sound" :aria-label="soundCaption" :title="soundCaption" @click="$emit('toggle-sound')">
			<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
				<path d="M4 9.5v5h3.5L12 19V5L7.5 9.5z" fill="currentColor" />
				<path v-if="isMuted" d="M16 9.5l5 5M21 9.5l-5 5" />
				<path v-else d="M16 9a4 4 0 0 1 0 6M18.7 6.5a8 8 0 0 1 0 11" />
			</svg>
			<span v-if="offersSound">Activar el sonido</span>
		</button>
		<div class="ct-reel-timeline">
			<i :style="{ width: progress * 100 + '%' }"></i>
			<input type="range" min="0" max="1" step="0.001" :value="progress" aria-label="Línea de tiempo"
				:aria-valuetext="Math.round(progress * 100) + ' %'" @input="$emit('seek', Number($event.target.value))">
		</div>
	</div>
</template>

<script>
/** Controles de toda pieza vertical, sea un video o una videografía: un toque pausa y la barra inferior muestra el avance. */
export default {
	name: 'ReelControls',
	props: {
		isPaused: { type: Boolean, required: true },
		isMuted: { type: Boolean, required: true },
		// El navegador impidió empezar con sonido: se ofrece activarlo con texto.
		offersSound: { type: Boolean, default: false },
		// De 0 a 1.
		progress: { type: Number, required: true }
	},
	computed: {
		playCaption() {
			if (this.isPaused) {
				return 'Reproducir';
			}
			return 'Pausar';
		},
		soundCaption() {
			if (this.isMuted) {
				return 'Activar el sonido';
			}
			return 'Silenciar';
		}
	}
};
</script>
