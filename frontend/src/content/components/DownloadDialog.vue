<template>
	<div class="ct-window" @click.self="$emit('close')">
		<div class="ct-window-box ct-download" role="dialog" aria-modal="true" :aria-label="'Descargar ' + caption">
			<header>
				<span>Descargar</span>
				<h2>{{ caption }}</h2>
				<button type="button" class="ct-close" aria-label="Cerrar" @click="$emit('close')">×</button>
			</header>
			<DataLoading v-if="!isReady" />
			<div v-else class="ct-download-body">
				<fieldset v-if="versions.length > 1">
					<legend>Edición</legend>
					<button v-for="(item, index) in versions" :key="item.id" type="button" class="ct-choice"
						:class="{ 'ct-current': index === versionIndex }" :aria-pressed="String(index === versionIndex)"
						@click="chooseVersion(index)">{{ item.caption }}</button>
				</fieldset>
				<fieldset v-if="levels.length > 1">
					<legend>Nivel</legend>
					<button v-for="(item, index) in levels" :key="item.Id" type="button" class="ct-choice"
						:class="{ 'ct-current': index === levelIndex }" :aria-pressed="String(index === levelIndex)"
						@click="levelIndex = index">{{ item.Name }}</button>
				</fieldset>
				<fieldset v-for="section in formatSections" :key="section.caption">
					<legend>{{ section.caption }}</legend>
					<div class="ct-formats">
						<button v-for="format in section.formats" :key="format.key" type="button" class="ct-format" :disabled="isWorking"
							@click="download(format.key)">
							<b>{{ format.extension }}</b>
							<span>{{ format.name }}</span>
						</button>
					</div>
				</fieldset>
				<div v-if="isWorking" class="ct-progress" role="status">
					<span>Preparando el archivo… {{ progress }} %</span>
					<div><i :style="{ width: progress + '%' }"></i></div>
				</div>
				<p v-if="hasFailed" class="ct-notice" role="alert">No fue posible crear el archivo.</p>
				<footer v-if="documents.length > 0">
					<a v-for="document in documents" :key="document.url" :href="document.url" target="_blank" rel="noopener">{{ document.caption }} ›</a>
				</footer>
			</div>
		</div>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { downloadFile, DATA_FORMATS, LOCATION_FORMATS, GEOMETRY_FORMATS } from '../classes/download';
import DataLoading from './DataLoading.vue';

export default {
	name: 'DownloadDialog',
	components: { DataLoading },
	props: {
		kind: { type: String, required: true },
		itemId: { type: [Number, String], required: true },
		caption: { type: String, required: true },
		// En las delimitaciones, sus versiones: { Id, Caption }.
		boundaryVersions: { type: Array, default: null }
	},
	data() {
		return { metric: null, versionIndex: 0, levelIndex: 0, isWorking: false, progress: 0, hasFailed: false };
	},
	computed: {
		isMetric() {
			return this.kind === 'metric';
		},
		isReady() {
			return !this.isMetric || this.metric !== null;
		},
		versions() {
			if (this.isMetric) {
				return this.metric.Versions.map((item) => ({ id: item.Version.Id, caption: item.Version.Name }));
			}
			return this.boundaryVersions.map((item) => ({ id: item.Id, caption: item.Caption || item.Name }));
		},
		version() {
			return this.metric.Versions[this.versionIndex];
		},
		levels() {
			if (!this.isMetric) {
				return [];
			}
			return this.version.Levels;
		},
		level() {
			return this.levels[this.levelIndex];
		},
		dataFormats() {
			if (this.isMetric && !this.level.HasArea) {
				return DATA_FORMATS.concat(LOCATION_FORMATS);
			}
			return DATA_FORMATS;
		},
		geometryFormats() {
			if (this.isMetric && !this.level.HasArea && !this.level.Dataset.AreSegments) {
				return [];
			}
			return GEOMETRY_FORMATS;
		},
		formatSections() {
			const sections = [{ caption: 'Datos', formats: this.dataFormats }];
			if (this.geometryFormats.length > 0) {
				sections.push({ caption: 'Datos con geometrías', formats: this.geometryFormats });
			}
			return sections;
		},
		documents() {
			if (!this.isMetric) {
				return [];
			}
			const workId = this.version.Version.WorkId;
			const base = window.host + '/services/metadata/';
			const documents = [{ caption: 'Metadatos (PDF)', url: base + 'GetWorkMetadataPdf?w=' + workId }];
			const work = this.version.Version.Work || this.version.Work;
			if (work && work.Metadata) {
				documents.push({
					caption: 'Diccionario de datos',
					url: base + 'GetWorkMetadataDictionary?m=' + work.Metadata.Id + '&w=' + workId + '&d=' + this.level.Dataset.Id
				});
			}
			return documents;
		}
	},
	created() {
		if (this.isMetric) {
			Api.getSelectedMetric(this.itemId).then((metric) => {
				this.metric = metric;
				this.versionIndex = metric.Versions.length - 1;
			});
		}
	},
	methods: {
		chooseVersion(index) {
			this.versionIndex = index;
			this.levelIndex = 0;
		},
		params(format) {
			if (!this.isMetric) {
				return { t: format, s: 'b', b: this.itemId, v: this.versions[this.versionIndex].id };
			}
			const params = { t: format, d: this.level.Dataset.Id, w: this.version.Version.WorkId };
			if (this.level.Partitions && this.level.Partitions.Mandatory) {
				params.g = this.level.Partitions.Values[0].Value;
			}
			return params;
		},
		download(format) {
			this.isWorking = true;
			this.hasFailed = false;
			this.progress = 0;
			downloadFile(this.kind, this.params(format), (progress) => {
				this.progress = progress;
			}).then(() => {
				this.isWorking = false;
			}).catch((error) => {
				this.isWorking = false;
				this.hasFailed = true;
				throw error;
			});
		}
	}
};
</script>
