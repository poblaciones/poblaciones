<template>
	<div class="ct-overlay ct-viewer" role="dialog" aria-modal="true" :aria-label="caption" @click.self="close"
		@wheel.prevent="turnWheel" @touchstart.passive="startSwipe" @touchend.passive="endSwipe">
		<button ref="close" type="button" class="ct-close" aria-label="Cerrar" @click="close">×</button>
		<div class="ct-viewer-box">
			<div class="ct-viewer-screen">
				<transition :name="transitionName">
					<div :key="current.Key" class="ct-viewer-slide">
						<VideographyPlayer v-if="isVideography" :videography="current.Data" />
						<VideoPlayer v-else :video="current.Data" autoplay />
					</div>
				</transition>
			</div>
			<button type="button" class="ct-viewer-destination" @click="leave">{{ destination }} ›</button>
		</div>
		<div class="ct-viewer-side">
			<div class="ct-viewer-moves">
				<button type="button" class="ct-arrow" aria-label="Anterior" :disabled="isFirst" @click="move(-1)">▲</button>
				<button type="button" class="ct-arrow ct-arrow-down" aria-label="Siguiente" :disabled="isLast" @click="move(1)">▼</button>
			</div>
			<button v-if="next" type="button" class="ct-viewer-next" :aria-label="'Siguiente: ' + captionOf(next)" @click="move(1)">
				<VideographyCover v-if="next.Kind === 'videography'" :key="next.Key" :videography="next.Data" />
				<img v-else :src="coverOf(next.Data)" alt="">
			</button>
		</div>
	</div>
</template>

<script>
import VideographyCover from './VideographyCover.vue';
import VideographyPlayer from './VideographyPlayer.vue';
import VideoPlayer from './VideoPlayer.vue';
import site from '../classes/site';
import { videographyTitle } from '../classes/videography';
import { viewer, currentItem, moveViewer, closeViewer, leaveToPage } from '../classes/viewer';

const SWIPE_DISTANCE = 60;
const STEP_MILLISECONDS = 640;

export default {
	name: 'VerticalViewer',
	components: { VideographyCover, VideographyPlayer, VideoPlayer },
	data() {
		return { transitionName: 'ct-viewer-down' };
	},
	computed: {
		current() {
			return currentItem();
		},
		next() {
			return viewer.items[viewer.position + 1] || null;
		},
		isFirst() {
			return viewer.position === 0;
		},
		isLast() {
			return this.next === null;
		},
		isVideography() {
			return this.current.Kind === 'videography';
		},
		caption() {
			return this.captionOf(this.current);
		},
		destination() {
			if (this.isVideography) {
				return 'Ver datos de ' + this.current.Data.lugar.nombre;
			}
			return 'Ver la página del video';
		}
	},
	mounted() {
		this.onKeyDown = (event) => {
			if (event.key === 'Escape') {
				this.close();
			} else if (event.key === 'ArrowDown') {
				event.preventDefault();
				this.move(1);
			} else if (event.key === 'ArrowUp') {
				event.preventDefault();
				this.move(-1);
			}
		};
		window.addEventListener('keydown', this.onKeyDown);
		document.body.style.overflow = 'hidden';
		this.$refs.close.focus();
	},
	beforeDestroy() {
		window.removeEventListener('keydown', this.onKeyDown);
		document.body.style.overflow = '';
	},
	methods: {
		captionOf(item) {
			if (item.Kind === 'videography') {
				return videographyTitle(item.Data);
			}
			return item.Data.Caption;
		},
		coverOf(video) {
			return site.media.url(video.Cover, video.CoverVersion);
		},
		move(step) {
			// Un gesto de rueda produce muchos sucesos: se atiende uno por paso.
			if (this.isMoving) {
				return;
			}
			this.isMoving = true;
			window.setTimeout(() => {
				this.isMoving = false;
			}, STEP_MILLISECONDS);
			if (step > 0) {
				this.transitionName = 'ct-viewer-down';
			} else {
				this.transitionName = 'ct-viewer-up';
			}
			moveViewer(this.$router, step);
		},
		turnWheel(event) {
			if (event.deltaY > 0) {
				this.move(1);
			} else if (event.deltaY < 0) {
				this.move(-1);
			}
		},
		startSwipe(event) {
			// Arrastrar la línea de tiempo no es un deslizamiento entre videos.
			this.isSeeking = event.target.closest('.sintesis-barra, .ct-player-timeline') !== null;
			this.swipeStart = { x: event.changedTouches[0].clientX, y: event.changedTouches[0].clientY };
		},
		endSwipe(event) {
			if (this.isSeeking) {
				return;
			}
			const horizontal = event.changedTouches[0].clientX - this.swipeStart.x;
			const vertical = event.changedTouches[0].clientY - this.swipeStart.y;
			if (Math.abs(horizontal) > Math.abs(vertical)) {
				if (horizontal < -SWIPE_DISTANCE) {
					this.leave();
				}
			} else if (vertical < -SWIPE_DISTANCE) {
				this.move(1);
			} else if (vertical > SWIPE_DISTANCE) {
				this.move(-1);
			}
		},
		close() {
			closeViewer(this.$router);
		},
		leave() {
			leaveToPage(this.$router);
		}
	}
};
</script>
