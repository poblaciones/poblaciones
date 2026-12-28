<template>
	<div v-if="page">
		<div class="ct-wrap ct-article">
			<p class="ct-preview-notice">Vista previa: así se verá en el sitio. Los cambios todavía no están guardados.</p>
		</div>
		<ArticleView :isNews="page.isNews" :caption="page.caption" :date="date" :updateDate="date"
			:imageAddress="page.imageAddress" :imageDescription="page.imageDescription" :body="page.body">
			<p v-if="page.workId" class="ct-actions">
				<router-link class="ct-button" :to="'/cartografia/' + page.workId">Ver la cartografía</router-link>
			</p>
		</ArticleView>
	</div>
	<p v-else class="ct-wrap ct-section ct-message">La vista previa se abre desde «studio», con el botón «Vista previa».</p>
</template>

<script>
import { PREVIEW_REQUEST, PREVIEW_CONTENT } from '@/common/previewMessages';
import pageTitle from '../classes/pageTitle';
import { formatDate } from '../classes/formats';
import ArticleView from '../components/ArticleView.vue';

export default {
	name: 'PreviewPage',
	components: { ArticleView },
	mixins: [pageTitle],
	data() {
		return { page: null };
	},
	computed: {
		title() {
			return 'Vista previa';
		},
		date() {
			return formatDate(this.page.date);
		}
	},
	created() {
		window.addEventListener('message', this.receive);
		if (window.opener) {
			window.opener.postMessage({ type: PREVIEW_REQUEST }, window.location.origin);
		}
	},
	beforeDestroy() {
		window.removeEventListener('message', this.receive);
	},
	methods: {
		receive(event) {
			// Solo se acepta lo que envía la ventana que abrió la vista previa.
			const isFromOpener = event.origin === window.location.origin && event.source === window.opener;
			if (isFromOpener && event.data && event.data.type === PREVIEW_CONTENT) {
				this.page = event.data.page;
			}
		}
	}
};
</script>
