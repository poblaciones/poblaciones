<template>
	<div class="ct-wrap ct-section">
		<h1>Catálogo</h1>
		<nav class="ct-pills" aria-label="Contenido">
			<router-link class="ct-pill" :class="{ 'ct-current': !isBoundaries }" to="/catalogo">Indicadores</router-link>
			<router-link class="ct-pill" :class="{ 'ct-current': isBoundaries }" to="/catalogo/delimitaciones">Delimitaciones</router-link>
		</nav>
		<input v-model="filter" type="search" class="ct-filter" placeholder="Filtrar" aria-label="Filtrar el catálogo">

		<p v-if="isLoading" class="ct-message">Cargando…</p>
		<p v-else-if="isEmpty" class="ct-message" role="status">No se encontraron elementos.</p>
		<template v-else-if="isBoundaries">
			<section v-for="(group, position) in shownBoundaries" :key="group.Name" class="ct-catalog-group" :style="groupStyle(position)">
				<h2>{{ group.Name }}</h2>
				<div v-for="item in group.Items" :key="item.Id" class="ct-catalog-item">
					<strong>{{ item.Name }}</strong>
					<span class="ct-soft">{{ item.Versions.map((version) => version.Name).join(', ') }}</span>
					<span class="ct-catalog-actions">
						<router-link :to="'/delimitacion/' + item.Id">Ver ficha</router-link>
						<a :href="mapAddress('/map/b' + item.Id)" target="_blank" rel="noopener">Abrir mapa</a>
						<button type="button" class="ct-link-button" @click="downloadBoundary(item)">Descargar</button>
					</span>
				</div>
			</section>
		</template>
		<template v-else>
			<section v-for="(group, position) in shownIndicators" :key="group.key" class="ct-catalog-group" :style="groupStyle(position)">
				<h2>{{ group.caption }}</h2>
				<div v-for="source in group.sources" :key="source.caption">
					<h3>{{ source.caption }}</h3>
					<div v-for="metric in source.metrics" :key="metric.Id" class="ct-catalog-item">
						<strong>{{ metric.Name }}</strong>
						<ul>
							<li v-for="version in metric.Versions" :key="version.Id">
								{{ version.Name }} · <span class="ct-soft">{{ levelsOf(version) }}</span>
							</li>
						</ul>
						<span class="ct-catalog-actions">
							<router-link :to="'/cartografia/' + latestWork(metric)">Ver ficha</router-link>
							<a :href="mapAddress('/map/#/l=' + metric.Id)" target="_blank" rel="noopener">Abrir mapa</a>
							<button type="button" class="ct-link-button" @click="downloadMetric(metric)">Descargar</button>
						</span>
					</div>
				</div>
			</section>
		</template>
		<DownloadDialog v-if="download" :kind="download.kind" :item-id="download.id" :caption="download.caption"
			:boundary-versions="download.versions" @close="download = null" />
	</div>
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { paletteOf } from '../classes/palette';
import { indicatorGroups, filterGroups, filterBoundaries } from '../classes/catalog';
import DownloadDialog from '../components/DownloadDialog.vue';

// El catálogo alterna tres familias de color, sin relación con los temas.
const GROUP_COLORS = ['celeste', 'lila', 'verde'];

export default {
	name: 'CatalogPage',
	components: { DownloadDialog },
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
		groupStyle(position) {
			return { background: paletteOf(GROUP_COLORS[position % GROUP_COLORS.length]).fondo };
		},
		levelsOf(version) {
			return version.Levels.map((level) => level.Name).join(', ');
		},
		latestWork(metric) {
			return metric.Versions[metric.Versions.length - 1].WorkId;
		},
		mapAddress(path) {
			return window.host + path;
		},
		downloadMetric(metric) {
			this.download = { kind: 'metric', id: metric.Id, caption: metric.Name, versions: null };
		},
		downloadBoundary(item) {
			this.download = { kind: 'boundary', id: item.Id, caption: item.Name, versions: item.Versions };
		}
	}
};
</script>
