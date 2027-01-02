<template>
	<NotFoundPage v-if="hasFailed" />
	<div v-else-if="work">
		<div class="ct-cover">
			<div class="ct-wrap ct-work-header" :class="{ 'ct-with-reel': hasReel }">
				<!-- Va antes del texto para que, en pantallas angostas, este lo rodee. -->
				<div v-if="hasReel" class="ct-work-reel">
					<VideoCard :video="work.Video" cover-only plays-in-place />
				</div>
				<div>
					<PageCrumbs :steps="[{ path: '/catalogo', caption: 'Catálogo' }]" />
					<h1>{{ work.Caption }}</h1>
					<p class="ct-people">
						<router-link v-for="author in work.Authors" :key="author.Slug" :to="'/autor/' + author.Slug">{{ author.Caption }}</router-link>
						<button v-if="work.Institutions.length > 0" type="button" class="ct-disclosure" :aria-label="institutionsCaption"
							:aria-expanded="String(showsInstitutions)" @click="showsInstitutions = !showsInstitutions">
							<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.4"
								stroke-linecap="round" stroke-linejoin="round"><path d="M5 9l7 7 7-7" /></svg>
						</button>
					</p>
					<p class="ct-people ct-soft ct-institutions" :class="{ 'ct-open': showsInstitutions }">
						<router-link v-for="institution in work.Institutions" :key="institution.Slug" :to="'/institucion/' + institution.Slug">{{ institution.Caption }}</router-link>
					</p>
					<component :is="abstractWrapper" v-if="work.Abstract" class="ct-lead">
						<!-- eslint-disable-next-line vue/no-v-html -->
						<div class="ct-rich" v-html="work.Abstract"></div>
					</component>
					<p class="ct-actions"><a class="ct-button" :href="mapUrl" target="_blank" rel="noopener">Abrir en el mapa</a></p>
				</div>
				<div v-if="!hasReel && work.Video" class="ct-work-video">
					<VideoCard :video="work.Video" />
				</div>
				<img v-else-if="imageAddress" class="ct-work-image" :src="imageAddress" alt="">
			</div>
		</div>

		<div class="ct-wrap ct-section ct-with-suggestions">
			<div>
				<section v-if="work.Metrics.length > 0">
					<h2>Indicadores</h2>
					<div class="ct-indicators">
						<button v-for="metric in work.Metrics" :key="metric.Id" type="button" class="ct-indicator"
							:class="{ 'ct-current': metric.Id === metricId }" :aria-pressed="String(metric.Id === metricId)" @click="choose(metric.Id)">
							<CountryMap :shapes="shapes" :values="mapValues[metric.Id]" :colors="mapColors" />
							<span>
								<strong v-if="headlines[metric.Id]">{{ headlines[metric.Id].value }}</strong>
								{{ metric.Name }}
								<small v-if="headlines[metric.Id]">{{ headlines[metric.Id].edition }}</small>
							</span>
						</button>
					</div>

					<div v-if="indicator" class="ct-indicator-data">
						<h3>{{ indicator.Caption }}</h3>
						<PillStrip v-if="indicator.Editions.length > 1" label="Edición" :options="editionOptions" :value="indicator.VersionId"
							@choose="load({ version: $event })" />
						<label v-if="indicator.Variables.length > 1" class="ct-field">Variable
							<select :value="indicator.VariableId" @change="load({ version: indicator.VersionId, variable: $event.target.value })">
								<option v-for="variable in indicator.Variables" :key="variable.Id" :value="variable.Id">{{ variable.Caption }}</option>
							</select>
						</label>
						<div v-if="places.length > 0" class="ct-filters">
							<span v-for="(place, position) in places" :key="place.Id" class="ct-chip">
								<router-link class="ct-chip-link" :to="'/lugar/' + place.Id" target="_blank"
									:title="'Ver la síntesis de ' + place.Caption + ' en una pestaña nueva'">
									{{ place.Caption }}
									<svg viewBox="0 0 24 24" width="15" height="15" aria-hidden="true" fill="none" stroke="currentColor"
										stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
										<path d="M14 4h6v6M20 4l-9 9M18 14v5H5V6h5" />
									</svg>
								</router-link>
								<button type="button" class="ct-chip-remove" :aria-label="'Quitar el filtro ' + place.Caption"
									@click="removeFilter(position)">×</button>
							</span>
						</div>
						<template v-if="indicator.Table">
							<div class="ct-summaries">
								<div v-if="total" class="ct-summary-card">
									<h4>{{ totalCaption }}</h4>
									<p v-for="(item, index) in total" :key="index"><strong>{{ item.value }}</strong> {{ item.label }}</p>
								</div>
								<div v-if="extremes" class="ct-summary-card">
									<h4>{{ indicator.Table.LevelCaptionPlural }}</h4>
									<p v-for="(item, index) in extremes" :key="index"><strong>{{ item.value }}</strong> {{ item.label }}</p>
								</div>
							</div>
							<DataTable :key="tableKey" :columns="columns" :rows="rows" :total="totalCells" :file-name="fileName"
								:source-text="sourceText" @drill="addFilter" />
						</template>
						<p v-else class="ct-soft">Este indicador no tiene datos desagregados para esta tabla.</p>
						<p>Fuente: {{ indicator.Source.Citation }}.
							<a :href="address(indicator.Source.Url)" target="_blank" rel="noopener">{{ address(indicator.Source.Url) }}</a></p>
						<p class="ct-actions">
							<a class="ct-button ct-light" :href="address(indicator.MapUrl)" target="_blank" rel="noopener">Ver el indicador en el mapa</a>
						</p>
					</div>
					<DataLoading v-else class="ct-indicator-data" />
				</section>

				<section class="ct-work-data">
					<!-- eslint-disable-next-line vue/no-v-html -->
					<div v-if="work.LongAbstract" class="ct-rich" v-html="work.LongAbstract"></div>
					<dl>
						<template v-for="item in facts">
							<dt :key="item.label">{{ item.label }}</dt>
							<!-- eslint-disable-next-line vue/no-v-html -->
							<dd v-if="item.isHtml" :key="item.label + 'value'" class="ct-rich" v-html="item.value"></dd>
							<dd v-else :key="item.label + 'value'">{{ item.value }}</dd>
						</template>
					</dl>
					<creativeCommons v-if="work.License" :license="work.License" />
					<ul>
						<li><a :href="metadataPdf" target="_blank" rel="noopener">Metadatos (PDF)</a></li>
						<li v-for="file in work.Files" :key="file.Id"><a :href="fileAddress(file)" target="_blank" rel="noopener">{{ file.Caption }}</a></li>
					</ul>
					<h3>Cómo citar</h3>
					<!-- eslint-disable-next-line vue/no-v-html -->
					<p v-html="citation"></p>
				</section>
			</div>
			<Suggestions page="work" :id="work.Id" />
		</div>
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import apa from '@/common/js/citationAPA';
import str from '@/common/framework/str';
import site from '../classes/site';
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { isNarrowScreen } from '../classes/screen';
import { markSeen } from '../classes/seen';
import { paletteOf } from '../classes/palette';
import { absoluteServerUrl } from '../classes/paths';
import { tableColumns, tableCells, totalSummary, extremesSummary } from '../classes/workTable';
import Suggestions from '../components/Suggestions.vue';
import VideoCard from '../components/VideoCard.vue';
import CountryMap from '../components/CountryMap.vue';
import PageCrumbs from '../components/PageCrumbs.vue';
import DataTable from '../components/DataTable.vue';
import PillStrip from '../components/PillStrip.vue';
import ExpandableText from '../components/ExpandableText.vue';
import DataLoading from '../components/DataLoading.vue';
import creativeCommons from '@/map/components/controls/creativeCommons';
import NotFoundPage from './NotFoundPage.vue';

// Los mapas de los botones se piden de a uno; pasada esta cantidad, al elegir el indicador.
const MAPS_LOADED_AHEAD = 8;

export default {
	name: 'WorkPage',
	components: { ExpandableText, PillStrip, Suggestions, VideoCard, CountryMap, DataTable, DataLoading, PageCrumbs, creativeCommons, NotFoundPage },
	mixins: [pageTitle],
	data() {
		return {
			workId: this.$route.params.id,
			work: null,
			metricId: null,
			indicator: null,
			// Lugares con que se filtra la tabla, del más amplio al más acotado.
			places: [],
			shapes: [],
			mapValues: {},
			headlines: {},
			// En pantallas angostas las instituciones se despliegan a pedido.
			showsInstitutions: false,
			isNarrow: isNarrowScreen(),
			hasFailed: false
		};
	},
	computed: {
		title() {
			if (this.work) {
				return this.work.Caption;
			}
			return '';
		},
		hasReel() {
			return Boolean(this.work.Video) && Number(this.work.Video.IsVertical) === 1;
		},
		institutionsCaption() {
			if (this.showsInstitutions) {
				return 'Ocultar las instituciones';
			}
			return 'Ver las instituciones';
		},
		abstractWrapper() {
			if (this.isNarrow) {
				return 'ExpandableText';
			}
			return 'div';
		},
		mapUrl() {
			return window.host + this.work.MapUrl + '/';
		},
		imageAddress() {
			if (this.work.Image) {
				return site.media.url(this.work.Image);
			}
			if (this.work.HasImage) {
				return window.host + '/services/works/GetWorkImage?w=' + this.work.Id;
			}
			return null;
		},
		editionOptions() {
			return this.indicator.Editions.map((edition) => ({ value: edition.VersionId, caption: edition.Caption }));
		},
		mapColors() {
			const palette = paletteOf('celeste');
			return [palette.fondo, palette.claro, palette.medio, palette.oscuro];
		},
		columns() {
			return tableColumns(this.indicator.Table);
		},
		rows() {
			const table = this.indicator.Table;
			// Un lugar sin desagregación abre su síntesis aparte, para no perder la cartografía.
			return table.Rows.map((row) => ({ id: row.Id, link: '/lugar/' + row.Id, target: '_blank', isDrillable: row.CanDrill,
				caption: row.Caption, cells: tableCells(table, row.Caption, row) }));
		},
		totalCaption() {
			if (this.indicator.Place) {
				return 'Total ' + this.indicator.Place.Caption;
			}
			return 'Total país';
		},
		fileName() {
			if (this.indicator.Place) {
				return this.indicator.Caption + ' - ' + this.indicator.Place.Caption;
			}
			return this.indicator.Caption;
		},
		totalCells() {
			const table = this.indicator.Table;
			if (!table.Total) {
				return null;
			}
			return tableCells(table, this.totalCaption, table.Total);
		},
		tableKey() {
			const parts = [this.indicator.MetricId, this.indicator.VersionId, this.indicator.VariableId];
			if (this.indicator.Place) {
				parts.push(this.indicator.Place.Id);
			}
			return parts.join('-');
		},
		total() {
			return totalSummary(this.indicator.Table);
		},
		extremes() {
			return extremesSummary(this.indicator.Table);
		},
		sourceText() {
			return 'Fuente: ' + this.indicator.Source.Citation + '. ' + absoluteServerUrl(this.indicator.Source.Url);
		},
		facts() {
			const facts = [
				{ label: 'Cobertura', value: this.work.Coverage },
				{ label: 'Período', value: this.work.Period },
				{ label: 'Metodología', value: this.work.Methods, isHtml: true },
				{ label: 'Referencias', value: this.work.References, isHtml: true }
			];
			return facts.filter((fact) => fact.value);
		},
		metadataPdf() {
			return window.host + '/services/metadata/GetWorkMetadataPdf?w=' + this.work.Id;
		},
		citation() {
			return apa.onlineMapCitation(str.EscapeHtml(this.work.AuthorsText), str.EscapeHtml(this.work.PublicationDate),
				str.EscapeHtml(this.work.Caption), str.EscapeHtml(absoluteServerUrl(this.work.Url)));
		}
	},
	created() {
		this.lastRequest = 0;
		Api.getWork(this.workId).then((work) => {
			this.work = work;
			markSeen('work/' + work.Id);
			if (work.Metrics.length > 0) {
				this.choose(work.Metrics[0].Id);
				this.loadMaps();
			}
		}).catch((error) => {
			this.hasFailed = true;
			throw error;
		});
		Api.getCountryShapes().then((result) => {
			this.shapes = result.Shapes;
		});
	},
	methods: {
		address(url) {
			return absoluteServerUrl(url);
		},
		fileAddress(file) {
			if (file.Web) {
				return file.Web;
			}
			return window.host + '/services/metadata/GetMetadataFile?m=' + this.work.MetadataId + '&f=' + file.FileId;
		},
		choose(metricId) {
			this.metricId = metricId;
			this.indicator = null;
			this.load({});
		},
		load(choice) {
			this.lastRequest++;
			const request = this.lastRequest;
			Api.getWorkMetricTable(this.work.Id, this.metricId, this.filtered(choice)).then((indicator) => {
				// Mientras se leía se pudo pedir otra tabla.
				if (request === this.lastRequest) {
					this.indicator = indicator;
				}
				// Los mapas y las cifras de los botones son del país entero.
				if (!indicator.Place) {
					this.keepMapValues(indicator);
				}
			});
		},
		filtered(choice) {
			if (this.places.length === 0) {
				return choice;
			}
			return { ...choice, place: this.places[this.places.length - 1].Id };
		},
		addFilter(row) {
			this.places.push({ Id: row.id, Caption: row.caption });
			this.reload();
		},
		// Quitar un filtro quita también los que dependen de él.
		removeFilter(position) {
			this.places.splice(position);
			this.reload();
		},
		reload() {
			this.load({ version: this.indicator.VersionId, variable: this.indicator.VariableId });
		},
		async loadMaps() {
			for (const metric of this.work.Metrics.slice(1, MAPS_LOADED_AHEAD)) {
				this.keepMapValues(await Api.getWorkMetricTable(this.work.Id, metric.Id, {}));
			}
		},
		keepHeadline(indicator) {
			const summary = indicator.Table && totalSummary(indicator.Table);
			const edition = indicator.Editions.find((item) => item.VersionId === indicator.VersionId);
			if (summary && edition) {
				this.$set(this.headlines, indicator.MetricId, { value: summary[0].value, edition: edition.Caption });
			}
		},
		keepMapValues(indicator) {
			this.keepHeadline(indicator);
			const table = indicator.Table;
			if (table && !table.IsCategorical) {
				const values = {};
				table.Rows.forEach(function (row) {
					if (row.Value !== null) {
						values[row.Id] = row.Value;
					}
				});
				this.$set(this.mapValues, indicator.MetricId, values);
			}
		}
	}
};
</script>
