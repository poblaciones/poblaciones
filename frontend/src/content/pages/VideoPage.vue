<template>
	<NotFoundPage v-if="isMissing" />
	<div v-else class="ct-wrap ct-section">
		<VideoDetail v-if="video" :video="video" />
		<DataLoading v-else fills-page />
	</div>
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { viewer } from '../classes/viewer';
import VideoDetail from '../components/VideoDetail.vue';
import NotFoundPage from './NotFoundPage.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'VideoPage',
	components: { DataLoading, VideoDetail, NotFoundPage },
	mixins: [pageTitle],
	data() {
		return { video: null, isMissing: false };
	},
	computed: {
		title() {
			if (this.video) {
				return this.video.Caption;
			}
			return '';
		}
	},
	created() {
		this.slug = this.$route.params.slug;
		Api.getVideo(this.slug).then((video) => {
			this.video = video;
			this.showInsideLongVideo();
		}).catch((error) => {
			this.isMissing = true;
			throw error;
		});
	},
	activated() {
		this.showInsideLongVideo();
	},
	methods: {
		/** La dirección de un reel con video largo lleva a la página del largo, con el reel superpuesto. */
		showInsideLongVideo() {
			if (this.video && this.video.LongVideo && !viewer.isOpen && this.$route.params.slug === this.slug) {
				this.$router.replace({ path: '/video/' + this.video.LongVideo.Slug, query: { corto: this.video.Slug } });
			}
		}
	}
};
</script>
