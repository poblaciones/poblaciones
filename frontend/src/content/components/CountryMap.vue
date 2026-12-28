<template>
	<svg viewBox="0 0 400 400" preserveAspectRatio="xMidYMid slice" aria-hidden="true" class="ct-country-map">
		<path v-for="[id, path] in shapes" :key="id" :d="path" :fill="colorOf(id)" :stroke="stroke" stroke-width="1.5"></path>
	</svg>
</template>

<script>
export default {
	name: 'CountryMap',
	props: {
		// [id del ítem, trazo]
		shapes: { type: Array, required: true },
		// id del ítem => valor
		values: { type: Object, default: null },
		colors: { type: Array, required: true }
	},
	data() {
		return { stroke: '#ffffff' };
	},
	computed: {
		range() {
			const numbers = Object.values(this.values || {});
			return { minimum: Math.min(...numbers), maximum: Math.max(...numbers) };
		}
	},
	methods: {
		colorOf(id) {
			if (!this.values || this.values[id] === undefined) {
				return '#dfe6e9';
			}
			const span = this.range.maximum - this.range.minimum;
			let position = 0;
			if (span > 0) {
				position = (this.values[id] - this.range.minimum) / span;
			}
			return this.colors[Math.min(this.colors.length - 1, Math.floor(position * this.colors.length))];
		}
	}
};
</script>
