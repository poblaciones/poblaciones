<template>
	<main class="ct-not-found">
		<h1>Página no encontrada</h1>
		<p>La dirección solicitada no existe.</p>
		<p><router-link to="/">Ir al inicio</router-link></p>
	</main>
</template>

<script>
export default {
	name: 'NotFoundPage'
};
</script>

<style scoped>
.ct-not-found {
	max-width: 960px;
	margin: 0 auto;
	padding: 48px 24px;
}
</style>
