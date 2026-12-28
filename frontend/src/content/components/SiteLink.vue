<template>
	<a v-if="isOutsideSite" :href="url" :target="target" rel="noopener"><slot></slot></a>
	<router-link v-else :to="'/' + url"><slot></slot></router-link>
</template>

<script>
// Los enlaces cargados en «studio» son rutas del sitio («novedades»), rutas del servidor («/ayuda») o direcciones completas.
export default {
	name: 'SiteLink',
	props: {
		url: { type: String, required: true }
	},
	computed: {
		isOutsideSite() {
			return this.url.startsWith('/') || /^https?:\/\//i.test(this.url);
		},
		target() {
			if (/^https?:\/\//i.test(this.url) || this.url.startsWith('/map')) {
				return '_blank';
			}
			return null;
		}
	}
};
</script>
