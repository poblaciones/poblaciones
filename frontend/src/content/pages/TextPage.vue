<template>
	<ArticlePage type="T" :slug="slug" />
</template>

<script>
import ArticlePage from './ArticlePage.vue';

export default {
	name: 'TextPage',
	components: { ArticlePage },
	data() {
		return { slug: this.$route.params.slug || this.$route.meta.slug };
	}
};
</script>
