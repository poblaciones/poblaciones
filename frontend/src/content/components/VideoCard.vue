<template>
	<article class="ct-card" :class="{ 'ct-vertical': isVertical, 'ct-compact': compact }">
		<div v-if="isPlayingInPlace" class="ct-in-place">
			<VideoPlayer :video="video" autoplay />
		</div>
		<div v-else class="ct-frame">
			<img v-if="video.Cover" :src="coverAddress" alt="" loading="lazy" @error="useFallbackCover">
			<button v-if="playsInPlace" type="button" class="ct-expand" :aria-label="'Ver en primer plano ' + video.Caption"
				@click="play"></button>
			<button type="button" class="ct-play" :aria-label="'Reproducir ' + video.Caption" @click="playFromButton">▶</button>
			<span v-if="wasSeen && !coverOnly" class="ct-seen">✓ Visto</span>
		</div>
		<template v-if="!coverOnly">
			<router-link class="ct-card-title" :to="address" :title="video.Caption">{{ video.Caption }}</router-link>
			<small v-if="isVertical">{{ duration }}</small>
			<small v-else>{{ video.TypeCaption }} · {{ duration }}</small>
		</template>
		<VideoOverlay v-if="isPlaying" :video="video" @close="isPlaying = false" />
	</article>
</template>

<script>
import site from '../classes/site';
import { isSeen } from '../classes/seen';
import { openViewer, viewer } from '../classes/viewer';
import { videoItem } from '../classes/viewerQueue';
import { formatDuration } from '../classes/formats';
import { isNarrowScreen } from '../classes/screen';

export default {
	name: 'VideoCard',
	components: { VideoOverlay: () => import('./VideoOverlay.vue'), VideoPlayer: () => import('./VideoPlayer.vue') },
	props: {
		video: { type: Object, required: true },
		compact: { type: Boolean, default: false },
		coverOnly: { type: Boolean, default: false },
		// El botón de reproducir lo pasa en el lugar de la miniatura, y esta lo abre en primer plano.
		playsInPlace: { type: Boolean, default: false }
	},
	data() {
		return { isPlaying: false, isPlayingInPlace: false };
	},
	computed: {
		wasSeen() {
			return isSeen('video/' + this.video.Id);
		},
		isVertical() {
			return Number(this.video.IsVertical) === 1;
		},
		/** Un reel con video largo se ve superpuesto en la página del largo. */
		address() {
			if (this.isVertical && this.video.LongSlug) {
				return { path: '/video/' + this.video.LongSlug, query: { corto: this.video.Slug } };
			}
			return { path: '/video/' + this.video.Slug };
		},
		coverAddress() {
			return site.media.url(this.video.Cover, this.video.CoverVersion);
		},
		duration() {
			return formatDuration(this.video.DurationSeconds);
		},
		isViewerOpen() {
			return viewer.isOpen;
		}
	},
	watch: {
		isViewerOpen(isOpen) {
			if (isOpen) {
				this.isPlayingInPlace = false;
			}
		}
	},
	deactivated() {
		this.isPlaying = false;
		this.isPlayingInPlace = false;
	},
	methods: {
		play() {
			if (this.isVertical) {
				openViewer(this.$router, [videoItem(this.video)], 0);
			} else {
				this.isPlaying = true;
			}
		},
		// En una pantalla angosta, un reel se ve siempre en primer plano.
		playFromButton() {
			if (this.playsInPlace && !isNarrowScreen()) {
				this.isPlayingInPlace = true;
			} else {
				this.play();
			}
		},
		useFallbackCover(event) {
			const fallback = site.media.fallbackUrl(this.video.Cover, this.video.CoverVersion);
			if (event.target.src !== fallback) {
				event.target.src = fallback;
			}
		}
	}
};
</script>
