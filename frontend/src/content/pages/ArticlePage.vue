<template>
	<NotFoundPage v-if="isMissing" />
	<article v-else-if="page" class="ct-wrap ct-section ct-article">
		<p v-if="isNews" class="ct-crumbs"><router-link to="/novedades">Novedades</router-link></p>
		<h1>{{ page.Caption }}</h1>
		<p v-if="isNews" class="ct-soft">{{ date }}</p>
		<p v-else class="ct-soft">Última modificación: {{ updateDate }}</p>
		<img v-if="isNews && page.Image" class="ct-article-image" :src="imageAddress" :alt="page.ImageDescription || ''">
		<!-- El cuerpo se sanea en el servidor al guardar. -->
		<div class="ct-body" v-html="body"></div>
		<p v-if="page.WorkId" class="ct-actions">
			<router-link class="ct-button" :to="'/cartografia/' + page.WorkId">Ver la cartografía</router-link>
		</p>
		<nav v-if="isNews" class="ct-adjacent">
			<router-link v-if="page.Previous" :to="'/novedades/' + page.Previous.Slug">‹ {{ page.Previous.Caption }}</router-link>
			<router-link v-if="page.Next" class="ct-next" :to="'/novedades/' + page.Next.Slug">{{ page.Next.Caption }} ›</router-link>
		</nav>
	</article>
	<p v-else class="ct-wrap ct-section ct-message">Cargando…</p>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { formatDate } from '../classes/formats';
import NotFoundPage from './NotFoundPage.vue';

// Novedades y páginas de texto comparten la forma del cuerpo.
export default {
	name: 'ArticlePage',
	components: { NotFoundPage },
	mixins: [pageTitle],
	props: {
		type: { type: String, required: true },
		slug: { type: String, required: true }
	},
	data() {
		return { page: null, isMissing: false };
	},
	computed: {
		isNews() {
			return this.type === 'N';
		},
		title() {
			if (this.page) {
				return this.page.Caption;
			}
			return '';
		},
		date() {
			return formatDate(this.page.Date);
		},
		updateDate() {
			return formatDate(this.page.UpdateDate);
		},
		imageAddress() {
			return site.media.url(this.page.Image);
		},
		body() {
			return site.media.rewriteBody(this.page.Body || '');
		}
	},
	created() {
		Api.getPage(this.type, this.slug).then((page) => {
			this.page = page;
		}).catch((error) => {
			this.isMissing = true;
			throw error;
		});
	}
};
</script>
