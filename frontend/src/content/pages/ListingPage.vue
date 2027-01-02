<template>
	<NotFoundPage v-if="isUnknown" />
	<div v-else>
		<div class="ct-cover" :style="coverStyle">
			<div class="ct-wrap">
				<h1>{{ title }}</h1>
			</div>
		</div>
		<div class="ct-wrap ct-section">
			<DataLoading v-if="isLoadingFirstTime" fills-page />
			<p v-if="isEmpty" class="ct-message">Todavía no hay contenidos aquí.</p>
			<h2 v-if="hasBothKinds">Videos</h2>
			<div class="ct-grid">
				<VideoCard v-for="video in videos" :key="video.Id" :video="video" />
			</div>
			<p v-if="hasMore" class="ct-actions">
				<button type="button" class="ct-button ct-light" :disabled="isLoading" @click="loadMore">Mostrar más</button>
			</p>
			<h2 v-if="hasBothKinds">Cartografías</h2>
			<div class="ct-grid">
				<WorkCard v-for="work in works" :key="work.Id" :work="work" />
			</div>
			<p v-if="hasMoreWorks" class="ct-actions">
				<button type="button" class="ct-button ct-light" :disabled="isLoadingWorks" @click="loadMoreWorks">Mostrar más</button>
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
import WorkCard from '../components/WorkCard.vue';
import DataLoading from '../components/DataLoading.vue';
import NotFoundPage from './NotFoundPage.vue';

export default {
	name: 'ListingPage',
	components: { DataLoading, VideoCard, WorkCard, NotFoundPage },
	mixins: [pageTitle],
	data() {
		// La página queda en memoria: conserva la ruta con la que se abrió.
		return {
			listingRoute: this.$route,
			videos: [],
			hasMore: false,
			isLoading: false,
			works: [],
			hasMoreWorks: false,
			isLoadingWorks: false
		};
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
		isLoadingFirstTime() {
			const isWaiting = this.isLoading || this.isLoadingWorks;
			return isWaiting && this.videos.length === 0 && this.works.length === 0;
		},
		isEmpty() {
			const isWaiting = this.isLoading || this.isLoadingWorks;
			return !isWaiting && this.videos.length === 0 && this.works.length === 0;
		},
		hasBothKinds() {
			return this.videos.length > 0 && this.works.length > 0;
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
			if (this.filters.topic) {
				this.loadMoreWorks();
			}
		}
	},
	methods: {
		loadMore() {
			this.isLoading = true;
			Api.getVideos(this.filters, this.videos.length).then((result) => {
				this.videos = this.videos.concat(result.Videos);
				this.hasMore = result.HasMore;
				this.isLoading = false;
			});
		},
		loadMoreWorks() {
			this.isLoadingWorks = true;
			Api.getTopicWorks(this.filters.topic, this.works.length).then((result) => {
				this.works = this.works.concat(result.Works);
				this.hasMoreWorks = result.HasMore;
				this.isLoadingWorks = false;
			});
		}
	}
};
</script>
