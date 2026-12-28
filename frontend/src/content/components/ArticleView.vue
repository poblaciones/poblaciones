<template>
	<article class="ct-wrap ct-section ct-article">
		<p v-if="isNews" class="ct-crumbs"><router-link to="/novedades">Novedades</router-link></p>
		<h1>{{ caption }}</h1>
		<p v-if="isNews" class="ct-soft">{{ date }}</p>
		<p v-else class="ct-soft">Última modificación: {{ updateDate }}</p>
		<img v-if="isNews && imageAddress" class="ct-article-image" :src="imageAddress" :alt="imageDescription || ''">
		<!-- El cuerpo publicado llega saneado por el servidor. -->
		<div class="ct-body" v-html="rewrittenBody"></div>
		<slot></slot>
	</article>
</template>

<script>
import site from '../classes/site';

export default {
	name: 'ArticleView',
	props: {
		isNews: { type: Boolean, required: true },
		caption: { type: String, required: true },
		date: { type: String, default: '' },
		updateDate: { type: String, default: '' },
		imageAddress: { type: String, default: null },
		imageDescription: { type: String, default: null },
		body: { type: String, default: '' }
	},
	computed: {
		rewrittenBody() {
			return site.media.rewriteBody(this.body || '');
		}
	}
};
</script>
