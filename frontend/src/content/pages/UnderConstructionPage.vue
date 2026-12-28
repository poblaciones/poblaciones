<template>
	<main class="ct-placeholder">
		<h1>{{ $route.meta.title }}</h1>
		<p>Página en construcción.</p>
	</main>
</template>

<script>
export default {
	name: 'UnderConstructionPage'
};
</script>

<style scoped>
.ct-placeholder {
	max-width: 960px;
	margin: 0 auto;
	padding: 48px 24px;
}
</style>
