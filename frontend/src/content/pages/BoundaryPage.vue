<template>
	<NotFoundPage v-if="hasFailed" />
	<div v-else-if="boundary">
		<div class="ct-cover">
			<div class="ct-wrap ct-work-header">
				<div>
					<PageCrumbs :steps="[{ path: '/catalogo', caption: 'Catálogo' }]" />
					<h1>{{ boundary.Caption }}</h1>
					<p class="ct-soft">Delimitación · {{ boundary.GroupCaption }}</p>
					<p class="ct-people">
						<router-link v-for="author in boundary.Authors" :key="author.Slug" :to="'/autor/' + author.Slug">{{ author.Caption }}</router-link>
					</p>
					<!-- eslint-disable-next-line vue/no-v-html -->
					<div v-if="boundary.Abstract" class="ct-lead ct-rich" v-html="boundary.Abstract"></div>
					<p>{{ count }} ítems</p>
					<p class="ct-actions">
						<a class="ct-button" :href="mapUrl" target="_blank" rel="noopener">Abrir en el mapa</a>
						<button type="button" class="ct-button ct-light" @click="isDownloading = true">Descargar</button>
					</p>
				</div>
				<svg v-if="boundary.Outline" viewBox="0 0 400 400" class="ct-boundary-outline" aria-hidden="true">
					<path :d="boundary.Outline"></path>
				</svg>
			</div>
		</div>
		<div class="ct-wrap ct-section">
			<PillStrip v-if="boundary.Versions.length > 1" label="Versión" :options="versionOptions" :value="boundary.VersionId" @choose="load" />
			<DataTable :key="boundary.VersionId" :columns="columns" :rows="rows" :file-name="boundary.Caption" :source-text="sourceText" :initial-rows="50" />
			<section v-if="boundary.MetadataId" class="ct-sources">
				<h2>Fuentes</h2>
				<p>{{ boundary.Citation }}.
					<a :href="address(boundary.Url)" target="_blank" rel="noopener">{{ address(boundary.Url) }}</a></p>
				<ul>
					<li><a :href="metadataPdf" target="_blank" rel="noopener">Metadatos (PDF)</a></li>
					<li v-for="file in boundary.Files" :key="file.Id"><a :href="fileAddress(file)" target="_blank" rel="noopener">{{ file.Caption }}</a></li>
				</ul>
			</section>
		</div>
		<DownloadDialog v-if="isDownloading" kind="boundary" :item-id="boundary.Id" :caption="boundary.Caption"
			:boundary-versions="currentVersion" @close="isDownloading = false" />
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { markSeen } from '../classes/seen';
import { absoluteServerUrl } from '../classes/paths';
import DataTable from '../components/DataTable.vue';
import PageCrumbs from '../components/PageCrumbs.vue';
import DownloadDialog from '../components/DownloadDialog.vue';
import NotFoundPage from './NotFoundPage.vue';
import PillStrip from '../components/PillStrip.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'BoundaryPage',
	components: { DataLoading, PillStrip, PageCrumbs, DataTable, DownloadDialog, NotFoundPage },
	mixins: [pageTitle],
	data() {
		return { boundaryId: this.$route.params.id, boundary: null, isDownloading: false, hasFailed: false };
	},
	computed: {
		title() {
			if (this.boundary) {
				return this.boundary.Caption;
			}
			return '';
		},
		versionOptions() {
			return this.boundary.Versions.map((version) => ({ value: version.Id, caption: version.Caption }));
		},
		count() {
			return this.boundary.Items.length;
		},
		mapUrl() {
			return window.host + this.boundary.MapUrl + '/';
		},
		metadataPdf() {
			return window.host + '/services/metadata/GetMetadataPdf?m=' + this.boundary.MetadataId + '&b=' + this.boundary.Id;
		},
		currentVersion() {
			return this.boundary.Versions.filter((version) => version.Id === this.boundary.VersionId);
		},
		hasPopulation() {
			return this.boundary.Items.some((item) => item.Population !== null);
		},
		columns() {
			const columns = [{ caption: 'Nombre', type: 'text' }, { caption: 'Código', type: 'text' }];
			if (this.hasPopulation) {
				columns.push({ caption: 'Población', type: 'number', decimals: 0 });
			}
			columns.push({ caption: 'Superficie (km²)', type: 'number', decimals: 2 });
			return columns;
		},
		rows() {
			return this.boundary.Items.map((item) => {
				const cells = [item.Caption, item.Code];
				if (this.hasPopulation) {
					cells.push(item.Population);
				}
				cells.push(item.Area);
				let link = null;
				if (item.HasPage) {
					link = '/lugar/' + item.Id;
				}
				return { id: item.Id, link: link, cells: cells };
			});
		},
		sourceText() {
			return 'Fuente: ' + this.boundary.Citation + '. ' + absoluteServerUrl(this.boundary.Url);
		}
	},
	created() {
		this.load(null);
	},
	methods: {
		load(versionId) {
			Api.getBoundary(this.boundaryId, versionId).then((boundary) => {
				markSeen('boundary/' + this.boundaryId);
				this.boundary = boundary;
			}).catch((error) => {
				this.hasFailed = true;
				throw error;
			});
		},
		address(url) {
			return absoluteServerUrl(url);
		},
		fileAddress(file) {
			if (file.Web) {
				return file.Web;
			}
			return window.host + '/services/metadata/GetMetadataFile?m=' + this.boundary.MetadataId + '&f=' + file.FileId;
		}
	}
};
</script>
