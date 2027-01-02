<template>
	<div>
		<div class="ct-watch" :class="{ 'ct-vertical': isVertical }">
			<div class="ct-watch-main">
				<PageCrumbs :steps="[collection]" />

				<div class="ct-watch-head">
					<div class="ct-watch-player">
						<!-- En una pantalla angosta, un reel se ve en primer plano: su página muestra la carátula. -->
						<VideoCard v-if="showsCoverOnly" :video="video" cover-only />
						<VideoPlayer v-else ref="player" :video="video" :autoplay="openShort === null && !viewer.isOpen"
							@second="currentSecond = $event" />
					</div>
					<div class="ct-watch-summary">
						<div class="ct-watch-title">
							<h1>{{ video.Caption }}</h1>
							<button v-if="video.Shorts.length > 0" type="button" class="ct-short-button" title="Ver video corto"
								aria-label="Ver video corto" @click="showShort(video.Shorts[0])">
								<svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true">
									<rect x="6" y="2" width="12" height="20" rx="3" fill="none" stroke="currentColor" stroke-width="2" />
									<path d="M10 8.5l5 3.5-5 3.5z" fill="currentColor" />
								</svg>
							</button>
						</div>
						<p class="ct-soft">{{ video.TypeCaption }} · {{ date }} · {{ duration }}</p>
						<p v-if="video.Summary" class="ct-lead">{{ video.Summary }}</p>
						<p class="ct-actions">
							<a v-for="source in works" :key="source.WorkId" class="ct-button" :href="mapAddress(source.WorkId)" target="_blank" rel="noopener">
								{{ mapButtonCaption(source) }}</a>
						</p>
					</div>
				</div>

				<div class="ct-watch-info">
					<template v-if="video.Chapters.length > 0">
						<h2>Capítulos</h2>
						<ol class="ct-chapters">
							<li v-for="(chapter, index) in video.Chapters" :key="chapter.Second">
								<button type="button" :class="{ 'ct-current': index === currentChapter }" @click="goTo(chapter)">
									<span>{{ timeOf(chapter) }}</span> {{ chapter.Caption }}
								</button>
							</li>
						</ol>
					</template>
					<component :is="descriptionWrapper" v-if="paragraphs.length > 0 || credits.length > 0" class="ct-description">
						<p v-for="paragraph in paragraphs" :key="paragraph" class="ct-paragraph">{{ paragraph }}</p>
						<div v-if="credits.length > 0" class="ct-credits">
							<p v-for="paragraph in credits" :key="paragraph" class="ct-paragraph">{{ paragraph }}</p>
						</div>
					</component>
					<div v-if="sources.length > 0" class="ct-source">
						<strong>Fuente</strong>
						<p v-for="source in sources" :key="source.path">
							<router-link :to="source.path">{{ source.caption }}</router-link>
							<a v-if="source.mapUrl" :href="source.mapUrl" target="_blank" rel="noopener">Ver en el mapa</a>
						</p>
					</div>
				</div>
			</div>

			<Suggestions class="ct-watch-suggestions" page="video" :id="Number(video.Id)" />
		</div>

		<section v-if="video.SameTopic" class="ct-same-topic">
			<router-link class="ct-row-link" :to="'/tema/' + video.SameTopic.Slug">
				<h2>Más sobre {{ video.SameTopic.Caption }}</h2>
				<span>Ver más ›</span>
			</router-link>
			<div class="ct-grid">
				<WorkCard v-for="work in video.SameTopic.Works" :key="'work' + work.Id" :work="work" />
				<VideoCard v-for="item in video.SameTopic.Videos" :key="item.Id" :video="item" />
			</div>
		</section>

	</div>
</template>

<script>
import VideoPlayer from './VideoPlayer.vue';
import VideoCard from './VideoCard.vue';
import Suggestions from './Suggestions.vue';
import WorkCard from './WorkCard.vue';
import PageCrumbs from './PageCrumbs.vue';
import site from '../classes/site';
import { isNarrowScreen } from '../classes/screen';
import { viewer, openViewer } from '../classes/viewer';
import { videoItem } from '../classes/viewerQueue';
import { collectionOfVideo } from '../classes/collections';
import { chapterIndexAt, formatDate, formatDuration, paragraphsOf } from '../classes/formats';
import ExpandableText from './ExpandableText.vue';

export default {
	name: 'VideoDetail',
	components: { Suggestions, VideoPlayer, VideoCard, WorkCard, PageCrumbs, ExpandableText },
	props: {
		video: { type: Object, required: true }
	},
	data() {
		return { currentSecond: 0, viewer: viewer, isNarrow: isNarrowScreen() };
	},
	computed: {
		isVertical() {
			return Number(this.video.IsVertical) === 1;
		},
		showsCoverOnly() {
			return this.isVertical && this.isNarrow;
		},
		/** El reel que pide la dirección: es la que se comparte. */
		openShort() {
			const short = this.video.Shorts.find((item) => item.Slug === this.$route.query.corto);
			return short || null;
		},
		date() {
			return formatDate(this.video.Date);
		},
		// En un reel la descripción queda al pie de la página: no hace falta plegarla.
		descriptionWrapper() {
			if (this.isVertical) {
				return 'div';
			}
			return 'ExpandableText';
		},
		duration() {
			return formatDuration(this.video.DurationSeconds);
		},
		collection() {
			const configuration = site.configuration;
			return collectionOfVideo(this.video, configuration.Links, configuration.VideoTypes);
		},
		works() {
			return this.video.Sources.filter((source) => source.WorkId !== null);
		},
		sources() {
			const sources = [];
			for (const source of this.video.Sources) {
				if (source.WorkId !== null) {
					sources.push({ path: '/cartografia/' + source.WorkId, caption: source.WorkCaption, mapUrl: this.mapAddress(source.WorkId) });
				} else if (source.BoundaryId !== null) {
					sources.push({ path: '/delimitacion/' + source.BoundaryId, caption: source.BoundaryCaption, mapUrl: null });
				}
			}
			return sources;
		},
		paragraphs() {
			// El resumen suele ser el primer párrafo de la descripción: no se repite.
			return paragraphsOf(this.video.Description).filter((paragraph) => paragraph !== this.video.Summary);
		},
		credits() {
			return paragraphsOf(this.video.Credits);
		},
		currentChapter() {
			return chapterIndexAt(this.video.Chapters, this.currentSecond);
		}
	},
	watch: {
		'viewer.isOpen'(isOpen) {
			if (isOpen && this.$refs.player) {
				this.$refs.player.pause();
			}
		},
		openShort: {
			immediate: true,
			handler(short) {
				if (short !== null && !viewer.isOpen) {
					// Se quita de la dirección para que, al cerrar el visor, no se vuelva a abrir.
					this.$router.replace({ path: this.$route.path }).then(() => this.showShort(short));
				}
			}
		}
	},
	methods: {
		showShort(short) {
			openViewer(this.$router, [videoItem(short)], 0);
		},
		// El nombre de la cartografía solo hace falta para distinguir los botones cuando hay varias.
		mapButtonCaption(source) {
			if (this.works.length === 1) {
				return 'Abrir datos en el mapa';
			}
			return 'Abrir datos en el mapa: ' + source.WorkCaption;
		},
		mapAddress(workId) {
			return window.host + '/map/' + workId;
		},
		timeOf(chapter) {
			return formatDuration(chapter.Second);
		},
		goTo(chapter) {
			this.$refs.player.seek(Number(chapter.Second));
		}
	}
};
</script>
