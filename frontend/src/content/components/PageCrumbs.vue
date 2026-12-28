<template>
	<nav class="ct-crumbs" aria-label="Ruta">
		<router-link to="/">Explorar</router-link>
		<template v-for="step in steps">
			<span :key="'separator' + step.path" aria-hidden="true"> › </span>
			<router-link :key="step.path" :to="step.path">{{ step.caption }}</router-link>
		</template>
	</nav>
</template>

<script>
export default {
	name: 'PageCrumbs',
	props: {
		// { path, caption }, del más general al más próximo.
		steps: { type: Array, required: true }
	}
};
</script>
