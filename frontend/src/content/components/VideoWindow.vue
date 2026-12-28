<template>
	<div class="ct-window" role="dialog" aria-modal="true" aria-label="Video" @click.self="close">
		<div class="ct-window-box">
			<button ref="close" type="button" class="ct-close" aria-label="Cerrar" @click="close">×</button>
			<p v-if="errorMessage" class="ct-message">{{ errorMessage }}</p>
			<VideoDetail v-else-if="video" :key="video.Id" :video="video" in-window />
			<DataLoading v-else />
		</div>
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import VideoDetail from './VideoDetail.vue';
import DataLoading from './DataLoading.vue';

export default {
	name: 'VideoWindow',
	components: { DataLoading, VideoDetail },
	props: {
		slug: { type: String, required: true }
	},
	data() {
		return { video: null, errorMessage: '' };
	},
	watch: {
		slug() {
			this.load();
		}
	},
	created() {
		this.load();
	},
	mounted() {
		this.onKeyDown = (event) => {
			if (event.key === 'Escape') {
				this.close();
			}
		};
		window.addEventListener('keydown', this.onKeyDown);
		document.body.style.overflow = 'hidden';
		this.$refs.close.focus();
	},
	beforeDestroy() {
		window.removeEventListener('keydown', this.onKeyDown);
		document.body.style.overflow = '';
	},
	methods: {
		load() {
			this.video = null;
			this.errorMessage = '';
			Api.getVideo(this.slug).then((video) => {
				this.video = video;
			}).catch((error) => {
				this.errorMessage = 'No fue posible cargar el video.';
				throw error;
			});
		},
		close() {
			if (site.videoWindowWasPushed) {
				site.videoWindowWasPushed = false;
				this.$router.back();
			} else {
				const query = { ...this.$route.query };
				delete query.video;
				this.$router.replace({ path: this.$route.path, query: query });
			}
		}
	}
};
</script>
