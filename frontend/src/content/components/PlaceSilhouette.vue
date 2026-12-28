<template>
	<svg viewBox="0 0 400 400" role="group" :aria-label="label" class="ct-silhouette" :class="{ 'ct-country': isCountry }">
		<path class="ct-silhouette-background" :d="silhouette.Background"></path>
		<a v-for="neighbor in silhouette.Neighbors" :key="neighbor.Id" :href="address(neighbor.Id)" :aria-label="neighbor.Caption"
			@click.prevent="$router.push(path(neighbor.Id))">
			<title>{{ neighbor.Caption }}</title>
			<path class="ct-neighbor" :d="neighbor.Path"></path>
		</a>
		<path class="ct-outline" :d="silhouette.Outline"></path>
	</svg>
</template>

<script>
import { placePath } from '../classes/paths';

export default {
	name: 'PlaceSilhouette',
	props: {
		silhouette: { type: Object, required: true },
		caption: { type: String, required: true },
		isCountry: { type: Boolean, default: false },
		edition: { type: String, default: null },
		latestEdition: { type: String, default: null }
	},
	computed: {
		label() {
			if (this.isCountry) {
				return this.caption + ' y sus divisiones';
			}
			return this.caption + ' y los lugares que lo rodean';
		}
	},
	methods: {
		path(id) {
			return placePath(id, this.edition, this.latestEdition);
		},
		address(id) {
			return this.$router.resolve(this.path(id)).href;
		}
	}
};
</script>
