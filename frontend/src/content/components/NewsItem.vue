<template>
	<article class="ct-news-item">
		<img v-if="item.Image" :src="imageAddress" :alt="item.ImageDescription || ''" loading="lazy">
		<div v-else class="ct-news-blank" aria-hidden="true"></div>
		<small class="ct-soft">{{ date }}</small>
		<h3>
			<router-link v-if="hasArticle" :to="'/novedades/' + item.Slug">{{ item.Caption }}</router-link>
			<router-link v-else-if="item.WorkId" :to="'/cartografia/' + item.WorkId">{{ item.Caption }}</router-link>
			<template v-else>{{ item.Caption }}</template>
		</h3>
		<p v-if="item.Summary">{{ item.Summary }}</p>
	</article>
</template>

<script>
import site from '../classes/site';
import { formatDate } from '../classes/formats';

export default {
	name: 'NewsItem',
	props: {
		item: { type: Object, required: true }
	},
	computed: {
		imageAddress() {
			return site.media.url(this.item.Image);
		},
		date() {
			return formatDate(this.item.Date);
		},
		hasArticle() {
			return Number(this.item.HasArticle) === 1;
		}
	}
};
</script>
