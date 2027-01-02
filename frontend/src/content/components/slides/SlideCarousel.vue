<template>
	<section v-if="slides.length > 0" class="ct-wrap ct-slides" aria-roledescription="carrusel" aria-label="Datos destacados"
		@mouseenter="isHeld = true" @mouseleave="isHeld = false" @focusin="isHeld = true" @focusout="isHeld = false">
		<div class="ct-slides-window">
			<div ref="track" class="ct-slides-track" :style="trackStyle" @click.capture="recordClick"
				@transitionend="showArrowsAfterSliding">
				<SlidePanel v-for="(slide, position) in slides" :key="slide.Id" :slide="slide" :topics="topics"
					:position="position" :total="slides.length" :class="{ 'ct-slide-hidden': position !== current }"
					:inert="position !== current" @change-topic="replaceSlide(position, $event)" />
			</div>
			<button type="button" class="ct-arrow ct-slide-arrow ct-slide-previous" :class="{ 'ct-arrow-waiting': isArrowHidden.previous }"
				aria-label="Lámina anterior" @click="move(-1)">‹</button>
			<button type="button" class="ct-arrow ct-slide-arrow ct-slide-next" :class="{ 'ct-arrow-waiting': isArrowHidden.next }"
				aria-label="Lámina siguiente" @click="move(1)">›</button>
		</div>
		<div class="ct-slides-controls">
			<button type="button" class="ct-slides-control" @click="showOthers">Ver otras</button>
			<div class="ct-slides-dots">
				<button v-for="(slide, position) in slides" :key="slide.Id" type="button" :aria-label="'Lámina ' + (position + 1)"
					:class="{ 'ct-current': position === current }" @click="showSlide(position)"></button>
			</div>
			<button type="button" class="ct-slides-control" @click="isPaused = !isPaused">{{ pauseCaption }}</button>
		</div>
	</section>
</template>

<script>
import Api from '../../classes/Api';
import { recordUsage } from '@/common/framework/usageEvents';
import SlidePanel from './SlidePanel.vue';

const SECONDS_PER_SLIDE = 8;

export default {
	name: 'SlideCarousel',
	components: { SlidePanel },
	data() {
		return {
			slides: [],
			topics: [],
			current: 0,
			isHeld: false,
			isPaused: false,
			isNextDay: false,
			isArrowHidden: { previous: false, next: false }
		};
	},
	computed: {
		trackStyle() {
			return { transform: 'translateX(' + (-100 * this.current) + '%)' };
		},
		pauseCaption() {
			if (this.isPaused) {
				return 'Reanudar';
			}
			return 'Pausar';
		}
	},
	watch: {
		current() {
			this.recordShown();
		}
	},
	created() {
		this.shownIds = new Set();
		this.isPaused = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
		this.load();
	},
	mounted() {
		this.start();
	},
	activated() {
		this.start();
	},
	deactivated() {
		this.stop();
	},
	beforeDestroy() {
		this.stop();
	},
	methods: {
		load() {
			const today = new Date().toISOString().substring(0, 10);
			Api.getSlides(this.isNextDay, today).then((result) => {
				this.slides = result.Slides;
				this.topics = result.Questions;
				this.showSlide(0);
				this.recordShown();
			}).finally(() => this.$emit('loaded'));
		},
		recordShown() {
			const slide = this.slides[this.current];
			if (slide && !this.shownIds.has(slide.Id)) {
				this.shownIds.add(slide.Id);
				recordUsage({ t: 'slideShown', id: slide.Id });
			}
		},
		recordClick(event) {
			if (event.target.closest('a[href]') !== null) {
				recordUsage({ t: 'slideClick', id: this.slides[this.current].Id });
			}
		},
		showOthers() {
			this.isNextDay = !this.isNextDay;
			this.load();
		},
		move(direction) {
			this.showSlide((this.current + direction + this.slides.length) % this.slides.length);
		},
		showSlide(position) {
			if (position !== this.current) {
				this.hideArrowsWhileSliding(position);
				this.current = position;
			}
		},
		// Durante el deslizamiento solo se ve la lámina que llega: la flecha del lado opuesto quedaría sin fondo.
		hideArrowsWhileSliding(position) {
			// Sin animación no hay transitionend que las vuelva a mostrar.
			if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
				const isDistant = Math.abs(position - this.current) > 1;
				const isForward = position > this.current;
				this.isArrowHidden.previous = isForward || isDistant;
				this.isArrowHidden.next = !isForward || isDistant;
			}
		},
		showArrowsAfterSliding(event) {
			if (event.target === this.$refs.track && event.propertyName === 'transform') {
				this.isArrowHidden.previous = false;
				this.isArrowHidden.next = false;
			}
		},
		replaceSlide(position, slideId) {
			Api.getSlide(slideId).then((slide) => {
				this.slides.splice(position, 1, slide);
			});
		},
		start() {
			this.stop();
			this.timer = window.setInterval(() => {
				if (!this.isPaused && !this.isHeld && !document.hidden && this.slides.length > 1) {
					this.move(1);
				}
			}, SECONDS_PER_SLIDE * 1000);
		},
		stop() {
			window.clearInterval(this.timer);
		}
	}
};
</script>
