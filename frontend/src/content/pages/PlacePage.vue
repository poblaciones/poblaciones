<template>
	<NotFoundPage v-if="hasFailed" />
	<div v-else-if="data" class="ct-wrap ct-section ct-with-suggestions">
		<div class="ct-place">
			<PlaceBreadcrumb :steps="data.Breadcrumb" :edition="data.Edition" :latest-edition="latestEdition" />
			<header class="ct-place-header">
				<div class="ct-place-map">
					<PlaceSilhouette v-if="data.Silhouette" :silhouette="data.Silhouette" :caption="data.Place.Caption"
						:is-country="data.Place.IsCountry" :edition="data.Edition" :latest-edition="latestEdition" />
					<a class="ct-button" :href="mapUrl" target="_blank" rel="noopener">Abrir en el mapa</a>
				</div>
				<div class="ct-place-intro">
					<div class="ct-place-facts">
						<div class="ct-place-title">
							<h1>{{ data.Place.Caption }}</h1>
							<p class="ct-soft">{{ data.Place.Description }}</p>
						</div>
						<div v-if="data.Summary.Population !== null" class="ct-summary">
							<p class="ct-population"><strong>{{ number(data.Summary.Population) }}</strong> habitantes</p>
							<p v-if="data.Summary.Households !== null" class="ct-households">en {{ number(data.Summary.Households) }} hogares</p>
							<p v-if="data.Summary.Change !== null" class="ct-change">{{ percent(data.Summary.Change) }} de variación desde {{ data.Summary.PreviousEdition }}</p>
							<p class="ct-soft">{{ data.Summary.Caption }}<template v-if="data.Summary.Note">, {{ data.Summary.Note }}</template></p>
						</div>
						<p v-else class="ct-summary">Sin datos de {{ data.Edition }} para este lugar.</p>
						<EditionPicker :editions="data.Editions" :edition="data.Edition" @choose="chooseEdition" />
					</div>
					<PlaceGeneralVideography :place-id="data.Place.Id" />
				</div>
			</header>

			<p v-if="!data.Summary.IsComparable" class="ct-notice">
				Los valores de {{ data.Edition }} no son comparables con los de {{ latestEdition }}: cambiaron los límites del lugar o la superficie relevada.
			</p>

			<div class="ct-comparisons">
				<ComparisonCard v-for="measure in leadingMeasures" :key="measure.Key" :measure="measure" :edition="data.Edition"
					@choose="moveToPlace" />
			</div>

			<PlaceVideographies :place-id="data.Place.Id" :open-topic="requestedTopic" without-general />

			<div v-if="remainingMeasures.length > 0" class="ct-comparisons">
				<ComparisonCard v-for="measure in remainingMeasures" :key="measure.Key" :measure="measure" :edition="data.Edition"
					@choose="moveToPlace" />
			</div>

			<section v-if="data.Regions.length > 0">
				<h2>Regiones</h2>
				<div class="ct-pills">
					<router-link v-for="region in data.Regions" :key="region.Id" class="ct-pill" :to="path(region.Id)">{{ region.Caption }}</router-link>
				</div>
			</section>

			<section v-if="data.Interiors" class="ct-subsection">
				<router-link class="ct-row-link" :to="listPath(data.Interiors.LevelSlug)">
					<h2>{{ data.Interiors.Caption }}, por población en {{ data.Edition }}</h2>
					<span>Ver tabla ›</span>
				</router-link>
				<ShowMore v-slot="{ visible }" :items="data.Interiors.Places" :initial="shownInteriors">
					<ol class="ct-ranking">
						<li v-for="item in visible" :key="item.Id">
							<router-link :to="path(item.Id)">
								<span>{{ item.Caption }}</span>
								<i><b :style="{ width: share(item) }"></b></i>
								<span>{{ number(item.Population) }}</span>
							</router-link>
						</li>
					</ol>
				</ShowMore>
			</section>
			<div v-if="data.Tables.length > 0" class="ct-pills">
				<router-link v-for="table in data.Tables" :key="table.LevelSlug" class="ct-pill" :to="listPath(table.LevelSlug)">
					{{ table.Caption }} <b>{{ number(table.Count) }}</b>
				</router-link>
			</div>

			<SourceList :sources="data.Sources" />
		</div>
		<Suggestions page="place" :id="data.Place.Id" />
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import { markSeen } from '../classes/seen';
import { viewer } from '../classes/viewer';
import PlaceVideographies from '../components/PlaceVideographies.vue';
import PlaceGeneralVideography from '../components/PlaceGeneralVideography.vue';
import { loadPlaceVideographies } from '../classes/placeVideographies';
import { loadVideography } from '../classes/videography';
import { recordUsage } from '@/common/framework/usageEvents';
import Vue from 'vue';
import site from '../classes/site';
import pageTitle from '../classes/pageTitle';
import placeStore from '../classes/placeStore';
import { placePath, placeListPath, mapUrlOfRegion } from '../classes/paths';
import { formatNumber, formatPercent } from '../classes/formats';
import Suggestions from '../components/Suggestions.vue';
import PlaceBreadcrumb from '../components/PlaceBreadcrumb.vue';
import PlaceSilhouette from '../components/PlaceSilhouette.vue';
import EditionPicker from '../components/EditionPicker.vue';
import ComparisonCard from '../components/ComparisonCard.vue';
import SourceList from '../components/SourceList.vue';
import ShowMore from '../components/ShowMore.vue';
import NotFoundPage from './NotFoundPage.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'PlacePage',
	components: { ShowMore, DataLoading, PlaceVideographies, PlaceGeneralVideography, Suggestions, PlaceBreadcrumb, PlaceSilhouette, EditionPicker, ComparisonCard, SourceList, NotFoundPage },
	mixins: [pageTitle],
	data() {
		const id = this.$route.params.id;
		const { edition, topic } = readSegments(this.$route.params);
		return { placeId: id, data: placeStore.get(id, edition), requestedEdition: edition, requestedTopic: topic, hasFailed: false };
	},
	computed: {
		title() {
			if (this.data) {
				return this.data.Place.Caption;
			}
			return '';
		},
		latestEdition() {
			return this.data.Summary.LatestEdition;
		},
		mapUrl() {
			return mapUrlOfRegion(this.data.Place.Id);
		},
		// Las videografías van a continuación de los gráficos de composición.
		leadingCount() {
			let count = this.data.Measures.length;
			this.data.Measures.forEach((measure, position) => {
				if (measure.Chart === 'B') {
					count = position + 1;
				}
			});
			return count;
		},
		leadingMeasures() {
			return this.data.Measures.slice(0, this.leadingCount);
		},
		remainingMeasures() {
			return this.data.Measures.slice(this.leadingCount);
		},
		// En el país la lista de provincias es lo último de la página.
		shownInteriors() {
			if (this.data.Place.IsCountry) {
				return 50;
			}
			return 10;
		}
	},
	watch: {
		// Cubre la primera carga y cada cambio de lugar o de año.
		data: {
			immediate: true,
			handler(data) {
				// Lo que pasa detrás del visor no cuenta como visita a la ficha.
				if (data && !viewer.isOpen) {
					markSeen('place/' + data.Place.Id);
					recordUsage({ t: 'place', id: data.Place.Id, edition: data.Edition });
				}
			}
		}
	},
	created() {
		this.preloadGeneralVideography();
		if (!this.data) {
			placeStore.load(this.placeId, this.requestedEdition).then((data) => {
				this.data = data;
			}).catch((error) => {
				this.hasFailed = true;
				throw error;
			});
		}
	},
	mounted() {
		this.applyTitle();
	},
	methods: {
		// Se pide a la par de la ficha, para que la principal empiece cuanto antes.
		preloadGeneralVideography() {
			loadPlaceVideographies(Number(this.placeId)).then((videographies) => {
				const general = videographies.find((videography) => videography.IsGeneral);
				if (general) {
					loadVideography(general);
				}
			});
		},
		number(value) {
			return formatNumber(value);
		},
		percent(value) {
			return formatPercent(value);
		},
		path(id) {
			return placePath(id, this.data.Edition, this.latestEdition);
		},
		listPath(levelSlug) {
			return placeListPath(levelSlug, this.data.Place.Id, this.data.Edition, this.latestEdition);
		},
		share(item) {
			const maximum = this.data.Interiors.Places[0].Population;
			return (item.Population / maximum * 100) + '%';
		},
		chooseEdition(edition) {
			const location = placePath(this.data.Place.Id, edition, this.latestEdition);
			this.showKeepingPosition(this.data.Place.Id, this.editionParam(edition), location, null);
		},
		moveToPlace({ id, zone, row }) {
			this.showKeepingPosition(id, this.editionParam(this.data.Edition), this.path(id), { zone: zone, row: row });
		},
		editionParam(edition) {
			if (edition === this.latestEdition) {
				return null;
			}
			return edition;
		},
		// La página de destino se pide antes, y se muestra con la tarjeta elegida a la misma altura.
		showKeepingPosition(id, edition, location, card) {
			placeStore.load(String(id), edition).then(() => {
				let previousTop = null;
				if (card) {
					const zone = card.row.closest('[data-zone]');
					previousTop = zone.getBoundingClientRect().top;
					zone.style.viewTransitionName = 'ct-card';
					card.row.style.viewTransitionName = 'ct-row';
				}
				const show = () => this.pushAndAlign(location, card, previousTop);
				const reducesMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
				if (document.startViewTransition && !reducesMotion) {
					document.startViewTransition(show).finished.then(clearTransitionNames);
				} else {
					show();
				}
			});
		},
		async pushAndAlign(location, card, previousTop) {
			const scrollTop = window.scrollY;
			site.keepScroll = true;
			await this.$router.push(location);
			await Vue.nextTick();
			window.scrollTo({ top: scrollTop, behavior: 'instant' });
			if (card) {
				const zones = document.querySelectorAll('[data-zone="' + card.zone + '"]');
				const zone = zones[zones.length - 1];
				if (zone) {
					window.scrollBy({ top: zone.getBoundingClientRect().top - previousTop, behavior: 'instant' });
					zone.style.viewTransitionName = 'ct-card';
					const selected = zone.querySelector('.ct-selected');
					if (selected) {
						selected.style.viewTransitionName = 'ct-row';
					}
				}
			}
			site.keepScroll = false;
		}
	}
};

/** La dirección es /lugar/{id}/{edición}/{tema}, con ambas partes opcionales. */
function readSegments(params) {
	const segments = [params.first, params.second].filter(Boolean);
	let edition = null;
	if (segments.length > 0 && /^\d/.test(segments[0])) {
		edition = segments.shift();
	}
	return { edition: edition, topic: segments[0] || null };
}

function clearTransitionNames() {
	document.querySelectorAll('[style*="view-transition-name"]').forEach(function (element) {
		element.style.viewTransitionName = '';
	});
}
</script>
