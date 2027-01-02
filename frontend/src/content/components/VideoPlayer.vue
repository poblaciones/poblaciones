<template>
	<div ref="scene" class="ct-scene" :class="{ 'ct-vertical': isVertical }">
		<video ref="video" :poster="posterAddress" :controls="!isVertical && !hasTimelineChapters" playsinline :preload="preloadMode"
			:loop="isVertical" @playing="onPlaying" @play="isPaused = false" @pause="isPaused = true" @timeupdate="onTimeUpdate"
			@volumechange="onVolumeChange" @error="useFallbackSource"></video>
		<ReelControls v-if="isVertical" :is-paused="isPaused && active" :is-muted="isMuted" :offers-sound="isForcedMute" :progress="progress"
			@toggle="toggle" @toggle-sound="toggleSound" @seek="seekToFraction" />
		<ChapterControls v-else-if="hasTimelineChapters" :media="elements.video" :stage="elements.scene" :chapters="chapters"
			@play="play" />
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import { createUsageTracker } from '../classes/usage';
import { markSeen, isSoundMuted, saveSoundPreference } from '../classes/seen';
import { releasePlayback } from '../classes/playback';
import ChapterControls from './ChapterControls.vue';
import ReelControls from './ReelControls.vue';

export default {
	name: 'VideoPlayer',
	components: { ChapterControls, ReelControls },
	props: {
		video: { type: Object, required: true },
		autoplay: { type: Boolean, default: false },
		// En el visor, el vecino está inactivo: descargado y detenido en el comienzo.
		active: { type: Boolean, default: true }
	},
	data() {
		return {
			chapters: this.video.Chapters || [],
			elements: null,
			isPaused: !this.autoplay,
			isMuted: false,
			isForcedMute: false,
			progress: 0,
			preloadMode: 'metadata'
		};
	},
	computed: {
		hasTimelineChapters() {
			return !this.isVertical && this.elements !== null && this.chapters.length > 0;
		},
		isVertical() {
			return Number(this.video.IsVertical) === 1;
		},
		posterAddress() {
			return site.media.url(this.video.Cover, this.video.CoverVersion);
		}
	},
	watch: {
		active(isActive) {
			if (isActive) {
				this.start();
			} else {
				this.$refs.video.pause();
				this.$refs.video.currentTime = 0;
				this.progress = 0;
			}
		}
	},
	created() {
		if (!this.active) {
			this.preloadMode = 'auto';
		}
		// Los listados no traen los capítulos: se piden al reproducir desde una miniatura.
		if (this.video.Chapters === undefined && !this.isVertical) {
			Api.getVideo(this.video.Slug).then((video) => {
				this.chapters = video.Chapters;
			});
		}
	},
	mounted() {
		this.elements = { video: this.$refs.video, scene: this.$refs.scene };
		this.tracker = createUsageTracker(this.video.Id,
			(id, event, fraction) => {
				if (event === 'half') {
					markSeen('video/' + id);
				}
				Api.registerUse(id, event, fraction);
			},
			(id, event, fraction) => Api.registerUseOnExit(id, event, fraction));
		this.onPageHide = () => this.tracker.close(true);
		window.addEventListener('pagehide', this.onPageHide);

		this.applySoundPreference();
		this.$refs.video.src = site.media.url(this.video.File, this.video.FileVersion);
		if (this.autoplay && this.active) {
			this.play();
		}
	},
	deactivated() {
		this.$refs.video.pause();
	},
	beforeDestroy() {
		this.isClosed = true;
		window.removeEventListener('pagehide', this.onPageHide);
		this.tracker.close(false);
		const player = this.$refs.video;
		player.pause();
		releasePlayback(player);
		// Libera la memoria de lo descargado.
		player.removeAttribute('src');
		player.load();
	},
	methods: {
		start() {
			this.applySoundPreference();
			this.isPaused = false;
			this.play();
		},
		applySoundPreference() {
			this.isMuted = isSoundMuted();
			this.$refs.video.muted = this.isMuted;
		},
		play() {
			const player = this.$refs.video;
			player.play().catch((error) => {
				// Sin un clic previo el navegador no permite sonido: se reproduce en silencio sin cambiar la preferencia.
				if (error.name === 'NotAllowedError' && !player.muted) {
					if (!this.isClosed && this.active) {
						this.isForcedMute = true;
						player.muted = true;
						this.play();
					}
				} else if (error.name !== 'AbortError' && error.name !== 'NotAllowedError') {
					throw error;
				}
			});
		},
		pause() {
			this.$refs.video.pause();
		},
		toggle() {
			if (this.$refs.video.paused) {
				this.play();
			} else {
				this.pause();
			}
		},
		toggleSound() {
			this.$refs.video.muted = !this.$refs.video.muted;
		},
		seek(second) {
			this.$refs.video.currentTime = second;
			this.play();
		},
		seekToFraction(fraction) {
			const player = this.$refs.video;
			if (player.duration > 0) {
				player.currentTime = fraction * player.duration;
				this.progress = fraction;
			}
		},
		onPlaying() {
			this.tracker.playing();
		},
		onTimeUpdate() {
			const player = this.$refs.video;
			if (player.duration > 0) {
				this.progress = player.currentTime / player.duration;
				this.tracker.progress(this.progress);
				this.$emit('second', player.currentTime);
			}
		},
		onVolumeChange() {
			const isMuted = this.$refs.video.muted;
			this.isMuted = isMuted;
			if (this.isForcedMute && isMuted) {
				return;
			}
			this.isForcedMute = false;
			if (isMuted !== isSoundMuted()) {
				saveSoundPreference(isMuted);
			}
		},
		useFallbackSource() {
			const player = this.$refs.video;
			const fallback = site.media.fallbackUrl(this.video.File, this.video.FileVersion);
			if (player.getAttribute('src') !== null && player.src !== fallback) {
				player.src = fallback;
			}
		}
	}
};
</script>
