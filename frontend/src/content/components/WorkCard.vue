<template>
	<article class="ct-card" :class="{ 'ct-compact': compact }">
		<div class="ct-frame" :style="frameStyle">
			<img v-if="imageAddress" :src="imageAddress" alt="" loading="lazy">
			<span v-if="wasSeen" class="ct-seen">✓ Visto</span>
		</div>
		<router-link class="ct-card-title" :to="path" :title="work.Caption">{{ work.Caption }}</router-link>
		<small :title="detail">{{ detail }}</small>
	</article>
</template>

<script>
import site from '../classes/site';
import { isSeen } from '../classes/seen';
import { paletteOf } from '../classes/palette';

export default {
	name: 'WorkCard',
	props: {
		work: { type: Object, required: true },
		compact: { type: Boolean, default: false }
	},
	computed: {
		wasSeen() {
			if (this.work.Type === 'boundary') {
				return isSeen('boundary/' + this.work.Id);
			}
			return isSeen('work/' + this.work.Id);
		},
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
			if (this.work.Image) {
				return site.media.url(this.work.Image);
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
