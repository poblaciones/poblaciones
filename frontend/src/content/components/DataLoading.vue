<template>
	<div class="ct-loading" :class="{ 'ct-page-loading': fillsPage }" role="status">
		<span class="ct-spinner" aria-hidden="true"></span>
		<span class="ct-screen-reader">Cargando…</span>
	</div>
</template>

<script>
export default {
	name: 'DataLoading',
	props: {
		// La espera es de la página entera y no de una parte de ella.
		fillsPage: { type: Boolean, default: false }
	}
};
</script>
