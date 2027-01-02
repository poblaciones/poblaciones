<template>
	<div class="ct-overlay ct-viewer" :class="{ 'ct-dragging': isDragging }" :style="viewerStyle" role="dialog" aria-modal="true"
		:aria-label="caption" @click.self="close" @wheel.prevent="turnWheel" @touchstart.passive="startSwipe"
		@touchmove.passive="dragSwipe" @touchend.passive="endSwipe" @touchcancel.passive="cancelSwipe">
		<button ref="close" type="button" class="ct-close" aria-label="Cerrar" @click="close">×</button>
		<div class="ct-viewer-box">
			<div class="ct-viewer-screen">
				<div v-for="slide in slides" :key="slide.item.Key" class="ct-viewer-slide" :style="slideStyle(slide)"
					:aria-hidden="String(slide.offset !== 0)" :inert="slide.offset !== 0">
					<VideographyPlayer v-if="slide.item.Kind === 'videography'" :videography="slide.item.Data" :active="slide.offset === 0" />
					<VideoPlayer v-else :video="slide.item.Data" :active="slide.offset === 0" autoplay />
					<ReelDetails :item="slide.item" @leave="leave" @open="openPath" />
				</div>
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
import ReelDetails from './ReelDetails.vue';
import VideographyCover from './VideographyCover.vue';
import VideographyPlayer from './VideographyPlayer.vue';
import VideoPlayer from './VideoPlayer.vue';
import site from '../classes/site';
import { createSwipe, dragSwipe, offsetOfSwipe, resultOfSwipe } from '../classes/swipe';
import { loadVideography, videographyTitle } from '../classes/videography';
import { viewer, currentItem, moveViewer, closeViewer, leaveToPage, leaveToPath } from '../classes/viewer';
import { mountedSlides } from '../classes/viewerQueue';

const WHEEL_STEP_MILLISECONDS = 640;
const LEAVE_MILLISECONDS = 200;
// Las vecinas ya están montadas; de la siguiente se adelanta la descarga.
const PRELOADED_DISTANCE = 2;

export default {
	name: 'VerticalViewer',
	components: { ReelDetails, VideographyCover, VideographyPlayer, VideoPlayer },
	data() {
		return { dragX: 0, dragY: 0, isDragging: false };
	},
	computed: {
		current() {
			return currentItem();
		},
		slides() {
			return mountedSlides(viewer.items, viewer.position);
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
		caption() {
			return this.captionOf(this.current);
		},
		destination() {
			if (this.current.Kind === 'videography') {
				return 'Ver datos de ' + this.current.Data.lugar.nombre;
			}
			return 'Ver la página del video';
		},
		viewerStyle() {
			if (this.dragX === 0) {
				return null;
			}
			return { transform: 'translateX(' + this.dragX + 'px)' };
		},
		/** Cambia al avanzar y también cuando llegan más piezas. */
		preloadedItem() {
			return viewer.items[viewer.position + PRELOADED_DISTANCE] || null;
		}
	},
	watch: {
		preloadedItem: {
			immediate: true,
			handler(item) {
				if (item !== null && item.Kind === 'videography') {
					loadVideography(item.Data);
				}
			}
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
		window.clearTimeout(this.leaveTimer);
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
		slideStyle(slide) {
			return { transform: 'translateY(calc(' + (slide.offset * 100) + '% + ' + this.dragY + 'px))' };
		},
		move(step) {
			moveViewer(this.$router, step);
		},
		// Un gesto de rueda produce muchos sucesos: se atiende uno por paso.
		turnWheel(event) {
			if (this.isTurning || event.deltaY === 0) {
				return;
			}
			this.isTurning = true;
			window.setTimeout(() => {
				this.isTurning = false;
			}, WHEEL_STEP_MILLISECONDS);
			if (event.deltaY > 0) {
				this.move(1);
			} else {
				this.move(-1);
			}
		},
		startSwipe(event) {
			this.swipe = null;
			// Arrastrar la línea de tiempo no es un deslizamiento entre videos, ni lo es un gesto con dos dedos.
			const isSeeking = event.target.closest('.ct-reel-timeline') !== null;
			if (!isSeeking && event.touches.length === 1) {
				const touch = event.touches[0];
				this.swipe = createSwipe(touch.clientX, touch.clientY, event.timeStamp);
			} else {
				this.cancelSwipe();
			}
		},
		dragSwipe(event) {
			if (this.swipe) {
				dragSwipe(this.swipe, event.touches[0].clientX, event.touches[0].clientY);
				const offset = offsetOfSwipe(this.swipe, this.isFirst, this.isLast);
				this.isDragging = this.swipe.axis !== null;
				this.dragX = offset.x;
				this.dragY = offset.y;
			}
		},
		endSwipe(event) {
			if (!this.swipe) {
				return;
			}
			const result = resultOfSwipe(this.swipe, event.timeStamp);
			this.isDragging = false;
			this.swipe = null;
			this.dragY = 0;
			if (result === 'leave') {
				this.dragX = -window.innerWidth;
				this.leaveTimer = window.setTimeout(this.leave, LEAVE_MILLISECONDS);
			} else {
				this.dragX = 0;
				if (result === 'next') {
					this.move(1);
				} else if (result === 'previous') {
					this.move(-1);
				}
			}
		},
		cancelSwipe() {
			this.swipe = null;
			this.isDragging = false;
			this.dragX = 0;
			this.dragY = 0;
		},
		close() {
			closeViewer(this.$router);
		},
		leave() {
			leaveToPage(this.$router);
		},
		openPath(path) {
			leaveToPath(this.$router, path);
		}
	}
};
</script>
