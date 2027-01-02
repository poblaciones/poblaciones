<template>
	<div class="ct-player" :class="{ 'ct-visible': isVisible }" @pointermove="showForAWhile" @pointerleave="hide"
		@keydown="pressKey">
		<button type="button" class="ct-player-surface" :aria-label="playCaption" @click="clickSurface"
			@dblclick="toggleFullscreen">
			<span v-if="isPaused" class="ct-reel-play" aria-hidden="true">
				<svg viewBox="0 0 24 24" fill="currentColor"><path d="M8 5v14l11-7z" /></svg>
			</span>
		</button>
		<div class="ct-player-bar">
			<div ref="timeline" class="ct-player-timeline" @pointermove="pointAt" @pointerleave="pointedSecond = null">
				<span v-show="pointedSecond !== null" ref="tooltip" class="ct-player-tooltip" :style="{ left: tooltipLeft + 'px' }">
					<video v-if="hasPointed" ref="preview" class="ct-player-preview" :src="media.currentSrc" preload="metadata"
						muted playsinline tabindex="-1" aria-hidden="true" @loadedmetadata="loadFrame" @seeked="showFrame"></video>
					<span class="ct-player-label">{{ timeOf(pointedSecond) }} <strong>{{ pointedCaption }}</strong></span>
				</span>
				<div class="ct-player-segments" aria-hidden="true">
					<span v-for="segment in segments" :key="segment.start" :style="{ flexGrow: segment.end - segment.start }">
						<i :style="{ width: progressOf(segment) }"></i>
					</span>
				</div>
				<input type="range" min="0" step="0.1" :max="duration" :value="currentTime" aria-label="Línea de tiempo"
					:aria-valuetext="timeOf(currentTime) + ' de ' + timeOf(duration) + ' ' + currentCaption" @input="seekTo">
			</div>
			<div class="ct-player-buttons">
				<button type="button" :aria-label="playCaption" :title="playCaption" @click="togglePlay">
					<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="currentColor">
						<path v-if="isPaused" d="M7 4.5v15l12-7.5z" />
						<path v-else d="M6 5h4v14H6zM14 5h4v14h-4z" />
					</svg>
				</button>
				<button type="button" :aria-label="soundCaption" :title="soundCaption" @click="toggleSound">
					<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor"
						stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
						<path d="M4 9.5v5h3.5L12 19V5L7.5 9.5z" fill="currentColor" />
						<path v-if="isMuted" d="M16 9.5l5 5M21 9.5l-5 5" />
						<path v-else d="M16 9a4 4 0 0 1 0 6M18.7 6.5a8 8 0 0 1 0 11" />
					</svg>
				</button>
				<span class="ct-player-time">{{ timeOf(currentTime) }} / {{ timeOf(duration) }}</span>
				<span class="ct-player-chapter">{{ currentCaption }}</span>
				<select :value="rate" aria-label="Velocidad" title="Velocidad" @change="changeRate">
					<option v-for="option in rates" :key="option" :value="option">{{ option }}×</option>
				</select>
				<button type="button" :aria-label="fullscreenCaption" :title="fullscreenCaption" @click="toggleFullscreen">
					<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor"
						stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
						<path v-if="isFullscreen" d="M9 4v5H4M15 4v5h5M9 20v-5H4M15 20v-5h5" />
						<path v-else d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5" />
					</svg>
				</button>
			</div>
		</div>
	</div>
</template>

<script>
import { formatDuration } from '../classes/formats';
import { chapterSegments, segmentProgress, placeTooltip } from '../classes/chapters';

const MILLISECONDS_VISIBLE = 2500;
const SECONDS_PER_ARROW = 5;
const TOOLTIP_MARGIN = 4;
const PREVIEW_PRECISION_SECONDS = 0.5;
const RATES = [0.5, 0.75, 1, 1.25, 1.5, 2];
const MEDIA_EVENTS = ['timeupdate', 'durationchange', 'play', 'pause', 'volumechange', 'ratechange', 'seeking'];

/**
 * Controles propios de un video con capítulos: los del navegador no pueden mostrarlos en la línea de tiempo.
 */
export default {
	name: 'ChapterControls',
	props: {
		/** El elemento «video» que manejan. */
		media: { required: true },
		// Lo que pasa a pantalla completa: incluye al video y a estos controles.
		stage: { required: true },
		chapters: { type: Array, required: true }
	},
	data() {
		return {
			currentTime: 0,
			duration: 0,
			isPaused: true,
			isMuted: false,
			rate: 1,
			isFullscreen: false,
			isPointerActive: false,
			pointedSecond: null,
			tooltipLeft: 0,
			// El video de la vista previa se pide recién cuando se la usa por primera vez.
			hasPointed: false,
			rates: RATES
		};
	},
	computed: {
		isVisible() {
			return this.isPaused || this.isPointerActive;
		},
		segments() {
			return chapterSegments(this.chapters, this.duration);
		},
		currentCaption() {
			return this.captionAt(this.currentTime);
		},
		pointedCaption() {
			return this.captionAt(this.pointedSecond);
		},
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
		},
		fullscreenCaption() {
			if (this.isFullscreen) {
				return 'Salir de pantalla completa';
			}
			return 'Pantalla completa';
		}
	},
	mounted() {
		this.onMediaChange = () => this.readMedia();
		MEDIA_EVENTS.forEach((name) => this.media.addEventListener(name, this.onMediaChange));
		this.onFullscreenChange = () => {
			this.isFullscreen = document.fullscreenElement === this.stage;
		};
		document.addEventListener('fullscreenchange', this.onFullscreenChange);
		this.readMedia();
	},
	beforeDestroy() {
		window.clearTimeout(this.hideTimer);
		MEDIA_EVENTS.forEach((name) => this.media.removeEventListener(name, this.onMediaChange));
		document.removeEventListener('fullscreenchange', this.onFullscreenChange);
	},
	methods: {
		readMedia() {
			this.currentTime = this.media.currentTime;
			if (Number.isFinite(this.media.duration)) {
				this.duration = this.media.duration;
			}
			this.isPaused = this.media.paused;
			this.isMuted = this.media.muted;
			this.rate = this.media.playbackRate;
		},
		timeOf(second) {
			return formatDuration(second);
		},
		captionAt(second) {
			let caption = '';
			this.segments.forEach(function (segment) {
				if (segment.start <= second) {
					caption = segment.caption;
				}
			});
			return caption;
		},
		progressOf(segment) {
			return (segmentProgress(segment, this.currentTime) * 100) + '%';
		},
		showForAWhile() {
			window.clearTimeout(this.hideTimer);
			this.isPointerActive = true;
			this.hideTimer = window.setTimeout(() => this.hide(), MILLISECONDS_VISIBLE);
		},
		hide() {
			this.isPointerActive = false;
		},
		// En una pantalla táctil, el primer toque solo muestra los controles.
		clickSurface() {
			const isTouchScreen = window.matchMedia('(hover: none)').matches;
			if (isTouchScreen && !this.isVisible) {
				this.showForAWhile();
			} else {
				this.togglePlay();
			}
		},
		togglePlay() {
			if (this.media.paused) {
				this.$emit('play');
			} else {
				this.media.pause();
			}
		},
		toggleSound() {
			this.media.muted = !this.media.muted;
		},
		seekTo(event) {
			this.media.currentTime = Number(event.target.value);
		},
		changeRate(event) {
			this.media.playbackRate = Number(event.target.value);
		},
		pointAt(event) {
			const bounds = event.currentTarget.getBoundingClientRect();
			const share = Math.min(Math.max((event.clientX - bounds.left) / bounds.width, 0), 1);
			this.pointedSecond = share * this.duration;
			this.hasPointed = true;
			this.$nextTick(() => {
				this.moveTooltip(share);
				this.showFrame();
			});
		},
		moveTooltip(share) {
			const player = this.$el.getBoundingClientRect();
			const timeline = this.$refs.timeline.getBoundingClientRect();
			const limits = {
				from: player.left + TOOLTIP_MARGIN - timeline.left,
				to: player.right - TOOLTIP_MARGIN - timeline.left
			};
			this.tooltipLeft = placeTooltip(share * timeline.width, this.$refs.tooltip.offsetWidth, limits);
		},
		loadFrame() {
			if (this.pointedSecond !== null) {
				this.$refs.preview.currentTime = this.pointedSecond;
			}
		},
		// Mientras busca un cuadro no se le pide otro: al terminar, va al último señalado.
		showFrame() {
			const preview = this.$refs.preview;
			if (preview && !preview.seeking && this.pointedSecond !== null
				&& Math.abs(preview.currentTime - this.pointedSecond) > PREVIEW_PRECISION_SECONDS) {
				preview.currentTime = this.pointedSecond;
			}
		},
		toggleFullscreen() {
			if (document.fullscreenElement === this.stage) {
				document.exitFullscreen();
			} else if (this.stage.requestFullscreen) {
				this.stage.requestFullscreen();
			} else {
				// El iPhone solo admite pantalla completa del video, con sus propios controles.
				this.media.webkitEnterFullscreen();
			}
		},
		pressKey(event) {
			// La línea de tiempo y la lista de velocidades ya responden a las flechas.
			if (event.target.matches('input, select')) {
				return;
			}
			if (event.key === 'k') {
				this.togglePlay();
			} else if (event.key === 'f') {
				this.toggleFullscreen();
			} else if (event.key === 'ArrowLeft') {
				event.preventDefault();
				this.media.currentTime -= SECONDS_PER_ARROW;
			} else if (event.key === 'ArrowRight') {
				event.preventDefault();
				this.media.currentTime += SECONDS_PER_ARROW;
			}
			this.showForAWhile();
		}
	}
};
</script>
