<template>
	<NotFoundPage v-if="isUnknown" />
	<div v-else>
		<div class="ct-cover" :style="coverStyle">
			<div class="ct-wrap">
				<h1>{{ title }}</h1>
			</div>
		</div>
		<div class="ct-wrap ct-section">
			<DataLoading v-if="isLoading && videos.length === 0" fills-page />
			<p v-if="isEmpty" class="ct-message">Todavía no hay videos aquí.</p>
			<div class="ct-grid">
				<VideoCard v-for="video in videos" :key="video.Id" :video="video" />
			</div>
			<p v-if="hasMore" class="ct-actions">
				<button type="button" class="ct-button ct-light" :disabled="isLoading" @click="loadMore">Mostrar más</button>
			</p>
		</div>
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { describeCollection } from '../classes/collections';
import { paletteOf } from '../classes/palette';
import VideoCard from '../components/VideoCard.vue';
import DataLoading from '../components/DataLoading.vue';
import NotFoundPage from './NotFoundPage.vue';

export default {
	name: 'ListingPage',
	components: { DataLoading, VideoCard, NotFoundPage },
	mixins: [pageTitle],
	data() {
		// La página queda en memoria: conserva la ruta con la que se abrió.
		return { listingRoute: this.$route, videos: [], hasMore: false, isLoading: false, isEmpty: false };
	},
	computed: {
		isTopic() {
			return this.listingRoute.name === 'topic';
		},
		topic() {
			return site.configuration.Topics.find((topic) => topic.Slug === this.listingRoute.params.slug);
		},
		collection() {
			return describeCollection(this.listingRoute.params.collection, site.configuration.Links, site.configuration.VideoTypes);
		},
		isUnknown() {
			if (this.isTopic) {
				return !this.topic;
			}
			return this.collection === null || this.collection.isRecent === true;
		},
		title() {
			if (this.isUnknown) {
				return '';
			}
			if (this.isTopic) {
				return this.topic.Caption;
			}
			return this.collection.caption;
		},
		filters() {
			if (this.isTopic) {
				return { topic: this.topic.Slug };
			}
			return this.collection.filters;
		},
		coverStyle() {
			if (this.isTopic && this.topic) {
				return { background: paletteOf(this.topic.Palette).fondo };
			}
			return {};
		}
	},
	created() {
		if (!this.isUnknown) {
			this.loadMore();
		}
	},
	methods: {
		loadMore() {
			this.isLoading = true;
			Api.getVideos(this.filters, this.videos.length).then((result) => {
				this.videos = this.videos.concat(result.Videos);
				this.hasMore = result.HasMore;
				this.isEmpty = this.videos.length === 0;
				this.isLoading = false;
			});
		}
	}
};
</script>
