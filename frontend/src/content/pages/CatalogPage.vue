<template>
	<div class="ct-wrap ct-section ct-catalog">
		<header class="ct-catalog-header">
			<div>
				<h1>Catálogo</h1>
				<p class="ct-soft">Indicadores y delimitaciones para ver en el mapa o descargar.</p>
			</div>
			<input v-model="filter" type="search" class="ct-catalog-search" :placeholder="searchPlaceholder" aria-label="Filtrar el catálogo">
		</header>
		<nav class="ct-catalog-tabs" aria-label="Contenido">
			<router-link :class="{ 'ct-current': !isBoundaries }" to="/catalogo">Indicadores</router-link>
			<router-link :class="{ 'ct-current': isBoundaries }" to="/catalogo/delimitaciones">Delimitaciones</router-link>
			<span v-if="!isLoading" class="ct-catalog-count" role="status">{{ countCaption }}</span>
		</nav>

		<DataLoading v-if="isLoading" fills-page />
		<p v-else-if="isEmpty" class="ct-message">No se encontraron elementos.</p>
		<div v-else class="ct-catalog-columns">
			<nav class="ct-catalog-index" aria-label="Temáticas">
				<button v-for="(group, position) in sections" :key="group.key" type="button" @click="moveTo(group.key)">
					<i :style="{ background: colorOf(position) }"></i>
					<span>{{ group.caption }}</span>
					<em>{{ group.count }}</em>
				</button>
			</nav>
			<div>
				<section v-for="(group, position) in sections" :id="anchorOf(group.key)" :key="group.key" class="ct-catalog-group"
					:style="{ '--ct-group': colorOf(position) }">
					<h2>{{ group.caption }}</h2>
					<div v-for="source in group.sources" :key="source.caption">
						<h3 v-if="source.caption">{{ source.caption }}</h3>
						<div class="ct-catalog-grid">
							<article v-for="item in source.items" :key="item.Id" class="ct-catalog-item">
								<router-link class="ct-catalog-name" :to="item.Path">{{ item.Name }}</router-link>
								<ul class="ct-catalog-editions" aria-label="Ediciones">
									<li v-for="edition in item.Editions" :key="edition">{{ edition }}</li>
								</ul>
								<p v-if="item.Levels" class="ct-soft ct-catalog-levels">{{ item.Levels }}</p>
								<div class="ct-catalog-actions">
									<a class="ct-button ct-small" :href="mapAddress(item.MapPath)" target="_blank" rel="noopener">Abrir en el mapa</a>
									<button type="button" class="ct-button ct-light ct-small" @click="openDownload(item)">Descargar</button>
								</div>
							</article>
						</div>
					</div>
				</section>
			</div>
		</div>
		<DownloadDialog v-if="download" :kind="download.kind" :item-id="download.id" :caption="download.caption"
			:boundary-versions="download.versions" @close="download = null" />
	</div>
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { paletteOf } from '../classes/palette';
import { indicatorGroups, filterGroups, filterBoundaries, indicatorSections, boundarySections } from '../classes/catalog';
import { formatNumber } from '../classes/formats';
import DownloadDialog from '../components/DownloadDialog.vue';
import DataLoading from '../components/DataLoading.vue';

// El catálogo alterna tres familias de color, sin relación con los temas.
const GROUP_COLORS = ['celeste', 'lila', 'verde'];

export default {
	name: 'CatalogPage',
	components: { DataLoading, DownloadDialog },
	mixins: [pageTitle],
	data() {
		return { isBoundaries: this.$route.params.section === 'delimitaciones', indicators: null, boundaries: null, filter: '', download: null };
	},
	computed: {
		title() {
			return 'Catálogo';
		},
		isLoading() {
			if (this.isBoundaries) {
				return this.boundaries === null;
			}
			return this.indicators === null;
		},
		isEmpty() {
			if (this.isBoundaries) {
				return this.shownBoundaries.length === 0;
			}
			return this.shownIndicators.length === 0;
		},
		shownIndicators() {
			return filterGroups(this.indicators, this.filter);
		},
		shownBoundaries() {
			return filterBoundaries(this.boundaries, this.filter);
		},
		sections() {
			if (this.isBoundaries) {
				return boundarySections(this.shownBoundaries);
			}
			return indicatorSections(this.shownIndicators);
		},
		searchPlaceholder() {
			if (this.isBoundaries) {
				return 'Buscar una delimitación';
			}
			return 'Buscar por nombre, fuente o año';
		},
		countCaption() {
			let count = 0;
			for (const section of this.sections) {
				count += section.count;
			}
			let noun = 'indicadores';
			if (this.isBoundaries) {
				noun = 'delimitaciones';
			}
			return formatNumber(count) + ' ' + noun;
		}
	},
	created() {
		if (this.isBoundaries) {
			Api.getCatalogBoundaries().then((groups) => {
				this.boundaries = groups;
			});
		} else {
			Api.getCatalogIndicators().then((groups) => {
				this.indicators = indicatorGroups(groups);
			});
		}
	},
	methods: {
		colorOf(position) {
			return paletteOf(GROUP_COLORS[position % GROUP_COLORS.length]).medio;
		},
		anchorOf(key) {
			return 'catalogo-' + key;
		},
		moveTo(key) {
			document.getElementById(this.anchorOf(key)).scrollIntoView({ behavior: 'smooth' });
		},
		mapAddress(path) {
			return window.host + path;
		},
		openDownload(item) {
			let kind = 'metric';
			if (this.isBoundaries) {
				kind = 'boundary';
			}
			this.download = { kind: kind, id: item.Id, caption: item.Name, versions: item.Versions };
		}
	}
};
</script>
