<template>
	<ArticlePage v-if="slug" type="N" :slug="slug" />
	<NewsPage v-else />
</template>

<script>
import ArticlePage from './ArticlePage.vue';
import NewsPage from './NewsPage.vue';

export default {
	name: 'NewsRoute',
	components: { ArticlePage, NewsPage },
	data() {
		// La página queda en memoria: conserva la dirección con que se abrió.
		return { slug: this.$route.params.slug };
	}
};
</script>
