<template>
	<div ref="scene" class="ct-scene" :class="{ 'ct-vertical': isVertical }">
		<video ref="video" :poster="posterAddress" :controls="!hasTimelineChapters" playsinline preload="metadata"
			:loop="isVertical" @playing="onPlaying" @timeupdate="onTimeUpdate" @volumechange="onVolumeChange"
			@error="useFallbackSource"></video>
		<ChapterControls v-if="hasTimelineChapters" :media="elements.video" :stage="elements.scene" :chapters="chapters"
			@play="play" />
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import { createUsageTracker } from '../classes/usage';
import { markSeen, isSoundMuted, saveSoundPreference } from '../classes/seen';
import ChapterControls from './ChapterControls.vue';

export default {
	name: 'VideoPlayer',
	components: { ChapterControls },
	props: {
		video: { type: Object, required: true },
		autoplay: { type: Boolean, default: false }
	},
	data() {
		return { chapters: this.video.Chapters || [], elements: null };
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
	created() {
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

		this.isForcedMute = false;
		const player = this.$refs.video;
		player.muted = isSoundMuted();
		player.src = site.media.url(this.video.File, this.video.FileVersion);
		if (this.autoplay) {
			this.play();
		}
	},
	deactivated() {
		this.$refs.video.pause();
	},
	beforeDestroy() {
		window.removeEventListener('pagehide', this.onPageHide);
		this.tracker.close(false);
		const player = this.$refs.video;
		player.pause();
		// Libera la memoria de lo descargado.
		player.removeAttribute('src');
		player.load();
	},
	methods: {
		play() {
			const player = this.$refs.video;
			player.play().catch((error) => {
				// Sin un clic previo el navegador no permite sonido: se reproduce en silencio sin cambiar la preferencia.
				if (error.name === 'NotAllowedError' && !player.muted) {
					this.isForcedMute = true;
					player.muted = true;
					this.play();
				} else if (error.name !== 'AbortError' && error.name !== 'NotAllowedError') {
					throw error;
				}
			});
		},
		pause() {
			this.$refs.video.pause();
		},
		seek(second) {
			this.$refs.video.currentTime = second;
			this.play();
		},
		onPlaying() {
			this.tracker.playing();
		},
		onTimeUpdate() {
			const player = this.$refs.video;
			if (player.duration > 0) {
				this.tracker.progress(player.currentTime / player.duration);
				this.$emit('second', player.currentTime);
			}
		},
		onVolumeChange() {
			const isMuted = this.$refs.video.muted;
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
