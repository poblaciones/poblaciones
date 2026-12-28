<template>
	<article class="ct-card ct-vertical" :class="{ 'ct-compact': compact }">
		<div class="ct-frame">
			<VideographyCover :videography="videography" />
			<button type="button" class="ct-play" :aria-label="'Reproducir ' + title" @click="play">▶</button>
		</div>
		<template v-if="!coverOnly">
			<button type="button" class="ct-card-title ct-link-button" @click="play">{{ title }}</button>
			<small>{{ videography.lugar.nombre }}</small>
			<small v-if="wasSeen" class="ct-seen">✓ Visto</small>
		</template>
	</article>
</template>

<script>
import { isSeen } from '../classes/seen';
import { videographyKey, videographyTitle } from '../classes/videography';
import { openViewer } from '../classes/viewer';
import { videographyItem } from '../classes/viewerQueue';
import VideographyCover from './VideographyCover.vue';

export default {
	name: 'VideographyCard',
	components: { VideographyCover },
	props: {
		videography: { type: Object, required: true },
		// Las que se pueden recorrer desde esta: si no se indican, se ve solo ella.
		list: { type: Array, default: null },
		compact: { type: Boolean, default: false },
		coverOnly: { type: Boolean, default: false }
	},
	computed: {
		title() {
			return videographyTitle(this.videography);
		},
		wasSeen() {
			return isSeen(videographyKey(this.videography));
		}
	},
	methods: {
		play() {
			let videographies = [this.videography];
			if (this.list) {
				videographies = this.list;
			}
			openViewer(this.$router, videographies.map(videographyItem), videographies.indexOf(this.videography));
		}
	}
};
</script>
