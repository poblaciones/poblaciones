<template>
	<article class="ct-card">
		<div class="ct-frame ct-work-frame" :style="frameStyle">
			<img v-if="imageAddress" :src="imageAddress" alt="" loading="lazy">
		</div>
		<router-link class="ct-card-title" :to="path">{{ work.Caption }}</router-link>
		<small>{{ detail }}</small>
	</article>
</template>

<script>
import site from '../classes/site';
import { paletteOf } from '../classes/palette';

export default {
	name: 'WorkCard',
	props: {
		work: { type: Object, required: true }
	},
	computed: {
		isBoundary() {
			return this.work.Type === 'boundary';
		},
		path() {
			if (this.isBoundary) {
				return '/delimitacion/' + this.work.Id;
			}
			return '/cartografia/' + this.work.Id;
		},
		imageAddress() {
			if (this.work.Cover) {
				return site.media.url(this.work.Cover.Path, this.work.Cover.Version);
			}
			if (this.work.HasImage) {
				return window.host + '/services/works/GetWorkImage?w=' + this.work.Id;
			}
			return null;
		},
		frameStyle() {
			if (this.work.Topic) {
				return { background: paletteOf(this.work.Topic.Palette).fondo };
			}
			return null;
		},
		detail() {
			const parts = [];
			if (this.isBoundary) {
				parts.push('Delimitación');
			}
			if (this.work.Topic) {
				parts.push(this.work.Topic.Caption);
			}
			if (this.work.Period) {
				parts.push(this.work.Period);
			}
			return parts.join(' · ');
		}
	}
};
</script>
