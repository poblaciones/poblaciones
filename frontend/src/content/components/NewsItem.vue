<template>
	<article class="ct-news-item">
		<!-- El título ya es un enlace al mismo lugar: la imagen no agrega otra parada al recorrido con teclado. -->
		<component :is="imageWrapper" :to="path" class="ct-news-image" tabindex="-1" aria-hidden="true">
			<img v-if="item.Image" :src="imageAddress" alt="" loading="lazy">
			<span v-else class="ct-news-blank"></span>
		</component>
		<small class="ct-soft">{{ date }}</small>
		<h3>
			<router-link v-if="path" :to="path">{{ item.Caption }}</router-link>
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
		path() {
			if (Number(this.item.HasArticle) === 1) {
				return '/novedades/' + this.item.Slug;
			}
			if (this.item.WorkId) {
				return '/cartografia/' + this.item.WorkId;
			}
			return null;
		},
		imageWrapper() {
			if (this.path) {
				return 'router-link';
			}
			return 'span';
		}
	}
};
</script>
