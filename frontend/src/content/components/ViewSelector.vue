<template>
	<div class="ct-pills" role="group" aria-label="Vista">
		<button type="button" class="ct-pill" :class="{ 'ct-current': value === 'types' }" @click="choose('types')">Por tipo</button>
		<button type="button" class="ct-pill" :class="{ 'ct-current': value === 'all' }" @click="choose('all')">Todo</button>
	</div>
</template>

<script>
import { saveViewPreference } from '../classes/viewPreference';

export default {
	name: 'ViewSelector',
	props: {
		value: { type: String, required: true }
	},
	methods: {
		choose(view) {
			saveViewPreference(view);
			this.$emit('input', view);
		}
	}
};
</script>
