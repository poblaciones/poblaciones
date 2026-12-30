<template>
	<div class="ct-wrap ct-section">
		<h1>Novedades</h1>
		<DataLoading v-if="news.length === 0 && !isEmpty" fills-page />
		<p v-if="isEmpty" class="ct-message">Todavía no hay novedades.</p>
		<section v-for="group in years" :key="group.year">
			<h2>{{ group.year }}</h2>
			<div class="ct-grid">
				<NewsItem v-for="item in group.items" :key="item.Id" :item="item" />
			</div>
		</section>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { yearOf } from '../classes/formats';
import NewsItem from '../components/NewsItem.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'NewsPage',
	components: { DataLoading, NewsItem },
	data() {
		return { news: [], isEmpty: false };
	},
	computed: {
		years() {
			const groups = [];
			this.news.forEach(function (item) {
				const year = yearOf(item.Date);
				let group = groups.find((candidate) => candidate.year === year);
				if (!group) {
					group = { year: year, items: [] };
					groups.push(group);
				}
				group.items.push(item);
			});
			return groups;
		}
	},
	created() {
		Api.getNews().then((news) => {
			this.news = news;
			this.isEmpty = news.length === 0;
		});
	}
};
</script>
