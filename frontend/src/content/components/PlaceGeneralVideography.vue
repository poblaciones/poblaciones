<template>
	<div v-if="videographies === null" class="ct-place-reel">
		<span class="ct-placeholder ct-placeholder-reel" aria-hidden="true"></span>
	</div>
	<div v-else-if="general" class="ct-place-reel">
		<div v-if="isPlayingInline" class="ct-reel-player">
			<VideographyPlayer :videography="general" starts-muted :loop="false" />
		</div>
		<VideographyCard v-else :videography="general" :list="videographies" cover-only />
	</div>
</template>

<script>
import VideographyCard from './VideographyCard.vue';
import VideographyPlayer from './VideographyPlayer.vue';
import { loadPlaceVideographies } from '../classes/placeVideographies';
import { viewer } from '../classes/viewer';

const DESKTOP = '(min-width: 861px)';
// La reproducción automática es al entrar, no al volver a un lugar ya visitado.
const autoplayedPlaces = new Set();

export default {
	name: 'PlaceGeneralVideography',
	components: { VideographyCard, VideographyPlayer },
	props: {
		placeId: { type: Number, required: true }
	},
	data() {
		return { videographies: null, isPlayingInline: false };
	},
	computed: {
		general() {
			if (this.videographies === null) {
				return undefined;
			}
			return this.videographies.find((videography) => videography.IsGeneral);
		},
		isViewerOpen() {
			return viewer.isOpen;
		}
	},
	watch: {
		isViewerOpen(isOpen) {
			if (isOpen) {
				this.isPlayingInline = false;
			}
		}
	},
	created() {
		loadPlaceVideographies(this.placeId).then((videographies) => {
			this.videographies = videographies;
			this.autoplay();
		});
	},
	// Al salir de la ficha o abrir el visor se desmonta, para que no quede sonando.
	deactivated() {
		this.isPlayingInline = false;
		this.isLeft = true;
	},
	methods: {
		autoplay() {
			if (this.general && !this.isLeft && !this.isViewerOpen && !autoplayedPlaces.has(this.placeId) && window.matchMedia(DESKTOP).matches) {
				autoplayedPlaces.add(this.placeId);
				this.isPlayingInline = true;
			}
		}
	}
};
</script>
