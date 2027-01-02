<template>
	<article class="ct-card ct-vertical" :class="{ 'ct-compact': compact }"
		@pointerenter="schedulePreload" @pointerleave="cancelPreload" @focusin="schedulePreload" @focusout="cancelPreload">
		<div class="ct-frame">
			<VideographyCover :key="videography.Hash" :videography="videography" />
			<button v-if="playsInPlace" type="button" class="ct-expand" :aria-label="'Ver en primer plano ' + title"
				@click="openInViewer"></button>
			<button type="button" class="ct-play" :aria-label="'Reproducir ' + title" @click="play">▶</button>
			<span v-if="wasSeen && !coverOnly" class="ct-seen">✓ Visto</span>
		</div>
		<template v-if="!coverOnly">
			<button type="button" class="ct-card-title ct-link-button" :title="title" @click="play">{{ title }}</button>
			<small>{{ videography.lugar.nombre }}</small>
		</template>
	</article>
</template>

<script>
import { isSeen } from '../classes/seen';
import { loadVideography, videographyKey, videographyTitle } from '../classes/videography';
import { openViewer } from '../classes/viewer';
import { videographyItem } from '../classes/viewerQueue';
import { isNarrowScreen } from '../classes/screen';
import VideographyCover from './VideographyCover.vue';

// Para no pedir las tarjetas sobre las que el puntero solo pasa.
const PRELOAD_DELAY_MS = 100;

export default {
	name: 'VideographyCard',
	components: { VideographyCover },
	props: {
		videography: { type: Object, required: true },
		// Las que se pueden recorrer desde esta: si no se indican, se ve solo ella.
		list: { type: Array, default: null },
		compact: { type: Boolean, default: false },
		coverOnly: { type: Boolean, default: false },
		// El botón de reproducir pide hacerlo en el lugar de la miniatura, y esta abre el visor.
		playsInPlace: { type: Boolean, default: false }
	},
	computed: {
		title() {
			return videographyTitle(this.videography);
		},
		wasSeen() {
			return isSeen(videographyKey(this.videography));
		}
	},
	beforeDestroy() {
		this.cancelPreload();
	},
	methods: {
		schedulePreload() {
			this.cancelPreload();
			this.preloadTimer = setTimeout(() => loadVideography(this.videography), PRELOAD_DELAY_MS);
		},
		cancelPreload() {
			clearTimeout(this.preloadTimer);
		},
		play() {
			if (this.playsInPlace && !isNarrowScreen()) {
				this.$emit('play-in-place');
			} else {
				this.openInViewer();
			}
		},
		openInViewer() {
			let videographies = [this.videography];
			if (this.list) {
				videographies = this.list;
			}
			openViewer(this.$router, videographies.map(videographyItem), videographies.indexOf(this.videography));
		}
	}
};
</script>
