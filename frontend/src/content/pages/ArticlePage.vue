<template>
	<NotFoundPage v-if="isMissing" />
	<ArticleView v-else-if="page" :isNews="isNews" :caption="page.Caption" :date="date" :updateDate="updateDate"
		:imageAddress="imageAddress" :imageDescription="page.ImageDescription" :body="page.Body">
		<p v-if="page.WorkId" class="ct-actions">
			<a v-if="!bodyOpensMap" class="ct-button" :href="mapUrl" target="_blank" rel="noopener">Abrir en el mapa</a>
			<router-link class="ct-button ct-light" :to="'/cartografia/' + page.WorkId">Ver la cartografía</router-link>
		</p>
		<nav v-if="isNews" class="ct-adjacent">
			<router-link v-if="page.Previous" :to="'/novedades/' + page.Previous.Slug">‹ {{ page.Previous.Caption }}</router-link>
			<router-link v-if="page.Next" class="ct-next" :to="'/novedades/' + page.Next.Slug">{{ page.Next.Caption }} ›</router-link>
		</nav>
	</ArticleView>
	<DataLoading v-else class="ct-wrap ct-section" fills-page />
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { formatDate } from '../classes/formats';
import NotFoundPage from './NotFoundPage.vue';
import ArticleView from '../components/ArticleView.vue';
import DataLoading from '../components/DataLoading.vue';

// Novedades y páginas de texto comparten la forma del cuerpo.
export default {
	name: 'ArticlePage',
	components: { DataLoading, ArticleView, NotFoundPage },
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
		mapUrl() {
			return window.host + '/map/' + this.page.WorkId;
		},
		// Algunas novedades ya traen su propio enlace, a una vista particular de la cartografía.
		bodyOpensMap() {
			const link = 'poblaciones\\.org/(?:map/|@)' + this.page.WorkId + '(?!\\d)[^"]*">(?:<strong>)?\\s*ver (?:el )?mapa';
			return new RegExp(link, 'i').test(this.page.Body);
		},
		imageAddress() {
			if (this.page.Image) {
				return site.media.url(this.page.Image);
			}
			return null;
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
