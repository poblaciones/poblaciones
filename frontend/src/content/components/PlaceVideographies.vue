<template>
	<section v-if="videographies.length > 0">
		<template v-if="shelf.length > 0">
			<h2>Videografías</h2>
			<div class="ct-videography-shelf">
				<VideographyCard v-for="videography in shelf" :key="videography.Topic"
					:videography="videography" :list="videographies" />
			</div>
		</template>
		<p class="ct-soft ct-music-credit">
			Música de las videografías: Kevin MacLeod (incompetech.com), licencia
			<a href="https://creativecommons.org/licenses/by/4.0/deed.es" target="_blank" rel="noopener">CC BY 4.0</a>.
		</p>
	</section>
</template>

<script>
import { openViewer, viewer } from '../classes/viewer';
import { videographyItem } from '../classes/viewerQueue';
import VideographyCard from './VideographyCard.vue';
import { loadPlaceVideographies } from '../classes/placeVideographies';

export default {
	name: 'PlaceVideographies',
	components: { VideographyCard },
	props: {
		placeId: { type: Number, required: true },
		// Tema de la dirección: la videografía se abre al entrar.
		openTopic: { type: String, default: null },
		// La ficha muestra la general en el encabezado y no la repite en la lista.
		withoutGeneral: { type: Boolean, default: false }
	},
	data() {
		return { videographies: [] };
	},
	computed: {
		shelf() {
			if (this.withoutGeneral) {
				return this.videographies.filter((videography) => !videography.IsGeneral);
			}
			return this.videographies;
		}
	},
	created() {
		const isArrivingByLink = this.openTopic !== null && !viewer.isOpen && !this.$route.query.recorrido;
		this.load().then(() => {
			if (isArrivingByLink) {
				this.openRequested();
			}
		});
	},
	methods: {
		load() {
			return loadPlaceVideographies(this.placeId).then((videographies) => {
				this.videographies = videographies;
			});
		},
		openRequested() {
			const position = this.videographies.findIndex((videography) => videography.Topic === this.openTopic);
			// Si el lugar ya no tiene datos para ese tema, queda su ficha.
			if (position >= 0) {
				openViewer(this.$router, this.videographies.map(videographyItem), position);
			}
		}
	}
};
</script>
