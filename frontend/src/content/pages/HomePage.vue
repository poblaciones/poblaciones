<template>
	<div>
		<h1 class="ct-screen-reader">Poblaciones</h1>
		<DataLoading v-if="!isOpeningReady" fills-page />
		<!-- Lo que sigue a las filas se vería al comienzo de la página mientras ellas no llegan. -->
		<div v-show="isOpeningReady" class="ct-home">
			<SlideCarousel v-if="showsSlides" @loaded="areSlidesLoaded = true" />
			<CardRow v-for="collection in collections" :key="collection.code" :collection="collection" @loaded="loadedRows++" />

			<section v-if="videographies.length > 0" class="ct-wrap ct-section">
				<h2>Lugares</h2>
				<div class="ct-videography-shelf">
					<VideographyCard v-for="videography in videographies" :key="videography.PlaceId + videography.Topic"
						:videography="videography" :list="videographies" />
				</div>
			</section>

			<section v-if="timelineYears.length > 0" class="ct-wrap">
				<div class="ct-timeline-strip">
					<div>
						<router-link class="ct-row-link" to="/linea-de-tiempo">
							<h2>Línea de tiempo</h2>
							<span>Ver más ›</span>
						</router-link>
						<p>Qué datos hay para cada año.</p>
					</div>
					<div class="ct-timeline-strip-years">
						<router-link v-for="(year, position) in timelineYears" :key="year" :to="'/linea-de-tiempo?anio=' + year"
							:style="{ background: colorOfAccess(position) }">{{ year }}</router-link>
					</div>
				</div>
			</section>

			<section v-if="latestNews.length > 0" class="ct-wrap ct-section">
				<router-link class="ct-row-link" to="/novedades">
					<h2>Novedades</h2>
					<span>Ver más ›</span>
				</router-link>
				<div class="ct-grid ct-news-row">
					<NewsItem v-for="item in latestNews" :key="item.Id" :item="item" />
				</div>
			</section>

			<DataLoading v-if="pendingRequests > 0" />
		</div>
	</div>
</template>

<script>
import site from '../classes/site';
import Api from '../classes/Api';
import { describeCollection } from '../classes/collections';
import { paletteOf } from '../classes/palette';
import { highlightedYears } from '../classes/timeline';
import CardRow from '../components/CardRow.vue';
import NewsItem from '../components/NewsItem.vue';
import VideographyCard from '../components/VideographyCard.vue';
import SlideCarousel from '../components/slides/SlideCarousel.vue';
import DataLoading from '../components/DataLoading.vue';

const TIMELINE_ACCESSES = 6;
const ACCESS_PALETTES = ['amarillo', 'celeste', 'verde', 'lila', 'durazno', 'turquesa'];

export default {
	name: 'HomePage',
	components: { CardRow, DataLoading, NewsItem, SlideCarousel, VideographyCard },
	data() {
		return {
			latestNews: [],
			videographies: [],
			timelineYears: [],
			pendingRequests: 3,
			loadedRows: 0,
			areSlidesLoaded: false,
			// En pantallas angostas las láminas no se muestran ni se piden.
			showsSlides: !window.matchMedia('(max-width: 860px)').matches
		};
	},
	computed: {
		collections() {
			const links = site.configuration.Links;
			const described = links.filter((link) => link.Block === 'home_row')
				.map((link) => describeCollection(link.Url, links));
			return described.filter((collection) => collection !== null);
		},
		isOpeningReady() {
			const areRowsLoaded = this.loadedRows >= this.collections.length;
			return areRowsLoaded && (this.areSlidesLoaded || !this.showsSlides);
		}
	},
	created() {
		Api.getNews().then((news) => {
			this.latestNews = news.slice(0, 4);
			this.pendingRequests--;
		});
		Api.getDailyVideographies().then((result) => {
			this.videographies = result.Covers;
			this.pendingRequests--;
		});
		Api.getTimeline().then((timeline) => {
			this.timelineYears = highlightedYears(timeline, TIMELINE_ACCESSES);
			this.pendingRequests--;
		});
	},
	methods: {
		colorOfAccess(position) {
			return paletteOf(ACCESS_PALETTES[position % ACCESS_PALETTES.length]).claro;
		}
	}
};
</script>
