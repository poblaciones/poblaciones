<template>
	<div>
		<h1 class="ct-screen-reader">Poblaciones</h1>
		<CardRow v-for="collection in collections" :key="collection.code" :collection="collection" />

		<section v-if="latestNews.length > 0" class="ct-wrap ct-section">
			<router-link class="ct-row-link" to="/novedades">
				<h2>Novedades</h2>
				<span>Ver más ›</span>
			</router-link>
			<div class="ct-grid">
				<NewsItem v-for="item in latestNews" :key="item.Id" :item="item" />
			</div>
		</section>
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import { describeCollection } from '../classes/collections';
import CardRow from '../components/CardRow.vue';
import NewsItem from '../components/NewsItem.vue';

export default {
	name: 'HomePage',
	components: { CardRow, NewsItem },
	data() {
		return { latestNews: [] };
	},
	computed: {
		collections() {
			const links = site.configuration.Links;
			const described = links.filter((link) => link.Block === 'home_row')
				.map((link) => describeCollection(link.Url, links));
			return described.filter((collection) => collection !== null);
		}
	},
	created() {
		Api.getNews().then((news) => {
			this.latestNews = news.slice(0, 4);
		});
	}
};
</script>
