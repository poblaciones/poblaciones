<template>
	<nav class="ct-crumbs" aria-label="Ruta">
		<router-link to="/">Explorar</router-link>
		<template v-for="(step, index) in steps">
			<span :key="'separator' + index" aria-hidden="true"> › </span>
			<span v-if="index === steps.length - 1 && !linkLast" :key="step.Id" aria-current="page">{{ step.Caption }}</span>
			<router-link v-else :key="step.Id" :to="path(step.Id)">{{ step.Caption }}</router-link>
		</template>
	</nav>
</template>

<script>
import { placePath } from '../classes/paths';

export default {
	name: 'PlaceBreadcrumb',
	props: {
		steps: { type: Array, required: true },
		edition: { type: String, default: null },
		latestEdition: { type: String, default: null },
		linkLast: { type: Boolean, default: false }
	},
	methods: {
		path(id) {
			return placePath(id, this.edition, this.latestEdition);
		}
	}
};
</script>
