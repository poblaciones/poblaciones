<template>
	<article class="ct-card" :class="{ 'ct-vertical': isVertical, 'ct-compact': compact }">
		<div class="ct-frame">
			<img v-if="video.Cover" :src="coverAddress" alt="" loading="lazy" @error="useFallbackCover">
			<button type="button" class="ct-play" :aria-label="'Reproducir ' + video.Caption" @click="play">▶</button>
		</div>
		<template v-if="!coverOnly">
			<router-link class="ct-card-title" :to="address">{{ video.Caption }}</router-link>
			<small v-if="!isVertical">{{ video.TypeCaption }} · {{ duration }}</small>
			<small v-if="wasSeen" class="ct-seen">✓ Visto</small>
		</template>
		<VideoOverlay v-if="isPlaying" :video="video" @close="isPlaying = false" />
	</article>
</template>

<script>
import site from '../classes/site';
import { isSeen } from '../classes/seen';
import { openViewer } from '../classes/viewer';
import { videoItem } from '../classes/viewerQueue';
import { formatDuration } from '../classes/formats';

export default {
	name: 'VideoCard',
	components: { VideoOverlay: () => import('./VideoOverlay.vue') },
	props: {
		video: { type: Object, required: true },
		compact: { type: Boolean, default: false },
		coverOnly: { type: Boolean, default: false }
	},
	data() {
		return { isPlaying: false };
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
		}
	},
	deactivated() {
		this.isPlaying = false;
	},
	methods: {
		play() {
			if (this.address.query) {
				this.$router.push(this.address);
			} else if (this.isVertical) {
				openViewer(this.$router, [videoItem(this.video)], 0);
			} else {
				this.isPlaying = true;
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
