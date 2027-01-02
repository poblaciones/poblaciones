<template>
	<section v-if="videos.length > 0 || works.length > 0" class="ct-row">
		<div class="ct-wrap ct-row-title">
			<router-link class="ct-row-link" :to="collection.path">
				<h2>{{ collection.caption }}</h2>
				<span>Ver más ›</span>
			</router-link>
			<div v-show="overflows" class="ct-arrows">
				<button class="ct-arrow" type="button" aria-label="Anteriores" @click="move(-1)">‹</button>
				<button class="ct-arrow" type="button" aria-label="Siguientes" @click="move(1)">›</button>
			</div>
		</div>
		<div ref="rail" class="ct-rail">
			<VideoCard v-for="video in videos" :key="video.Id" :video="video" />
			<WorkCard v-for="work in works" :key="work.Type + work.Id" :work="work" />
		</div>
	</section>
</template>

<script>
import Api from '../classes/Api';
import VideoCard from './VideoCard.vue';
import WorkCard from './WorkCard.vue';

export default {
	name: 'CardRow',
	components: { VideoCard, WorkCard },
	props: {
		collection: { type: Object, required: true }
	},
	data() {
		return { videos: [], works: [], overflows: false };
	},
	created() {
		this.load().then(() => this.$nextTick(this.watchRailSize)).finally(() => this.$emit('loaded'));
	},
	beforeDestroy() {
		if (this.sizeObserver) {
			this.sizeObserver.disconnect();
		}
	},
	methods: {
		load() {
			if (this.collection.isRecent) {
				return Api.getRecent().then((works) => {
					this.works = works;
				});
			}
			const requests = [Api.getVideos(this.collection.filters, 0).then((result) => {
				this.videos = result.Videos;
			})];
			if (this.collection.filters.topic) {
				requests.push(Api.getTopicWorks(this.collection.filters.topic, 0).then((result) => {
					this.works = result.Works;
				}));
			}
			return Promise.all(requests);
		},
		// La fila puede llenarse mientras está oculta: se mide de nuevo cada vez que cambia su tamaño.
		watchRailSize() {
			const rail = this.$refs.rail;
			if (rail) {
				this.sizeObserver = new ResizeObserver(this.measure);
				this.sizeObserver.observe(rail);
			}
		},
		measure() {
			const rail = this.$refs.rail;
			if (rail) {
				this.overflows = rail.scrollWidth > rail.clientWidth + 1;
			}
		},
		move(direction) {
			const rail = this.$refs.rail;
			rail.scrollBy({ left: direction * rail.clientWidth, behavior: 'smooth' });
		}
	}
};
</script>
