<template>
	<div class="ct-overlay" :class="{ 'ct-vertical': isVertical }" role="dialog" aria-modal="true" :aria-label="video.Caption"
		@click.self="$emit('close')">
		<button ref="close" type="button" class="ct-close" aria-label="Cerrar" @click="$emit('close')">×</button>
		<div class="ct-overlay-box">
			<VideoPlayer :video="video" autoplay />
		</div>
	</div>
</template>

<script>
import VideoPlayer from './VideoPlayer.vue';

export default {
	name: 'VideoOverlay',
	components: { VideoPlayer },
	props: {
		video: { type: Object, required: true }
	},
	computed: {
		isVertical() {
			return Number(this.video.IsVertical) === 1;
		}
	},
	mounted() {
		this.onKeyDown = (event) => {
			if (event.key === 'Escape') {
				this.$emit('close');
			}
		};
		window.addEventListener('keydown', this.onKeyDown);
		this.$refs.close.focus();
	},
	beforeDestroy() {
		window.removeEventListener('keydown', this.onKeyDown);
	}
};
</script>
