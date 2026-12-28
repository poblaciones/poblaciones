<template>
	<div class="ct-window" @click.self="$emit('close')">
		<div class="ct-window-box ct-dialog" role="dialog" aria-modal="true" :aria-label="'Descargar ' + caption">
			<button type="button" class="ct-close" aria-label="Cerrar" @click="$emit('close')">×</button>
			<h2>Descargar {{ caption }}</h2>
			<p v-if="!isReady">Cargando…</p>
			<template v-else>
				<div class="ct-fields">
					<label v-if="versions.length > 1">Edición
						<select v-model="versionIndex" @change="levelIndex = 0">
							<option v-for="(item, index) in versions" :key="item.id" :value="index">{{ item.caption }}</option>
						</select>
					</label>
					<label v-if="levels.length > 1">Nivel
						<select v-model="levelIndex">
							<option v-for="(item, index) in levels" :key="item.Id" :value="index">{{ item.Name }}</option>
						</select>
					</label>
				</div>
				<h3>Datos</h3>
				<div class="ct-pills">
					<button v-for="format in dataFormats" :key="format.key" type="button" class="ct-pill" :disabled="isWorking"
						@click="download(format.key)">{{ format.caption }}</button>
				</div>
				<template v-if="geometryFormats.length > 0">
					<h3>Geometrías</h3>
					<div class="ct-pills">
						<button v-for="format in geometryFormats" :key="format.key" type="button" class="ct-pill" :disabled="isWorking"
							@click="download(format.key)">{{ format.caption }}</button>
					</div>
				</template>
				<p v-if="documents.length > 0" class="ct-actions">
					<a v-for="document in documents" :key="document.url" :href="document.url" target="_blank" rel="noopener">{{ document.caption }}</a>
				</p>
				<p v-if="isWorking" role="status">Preparando el archivo… {{ progress }} %</p>
				<p v-if="hasFailed" class="ct-notice" role="alert">No fue posible crear el archivo.</p>
			</template>
		</div>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { downloadFile, DATA_FORMATS, LOCATION_FORMATS, GEOMETRY_FORMATS } from '../classes/download';

export default {
	name: 'DownloadDialog',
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
