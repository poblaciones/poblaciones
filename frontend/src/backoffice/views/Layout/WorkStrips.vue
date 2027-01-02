<template>
	<div class="workStrips">
		<div class="strip">
			<md-button v-if="Work.CanEdit()" class="md-raised md-primary stripButton" :disabled="!Work.HasChanges()" data-testid="franja.publicar" @click="publish">
				<md-icon>public</md-icon> Publicar
			</md-button>
			<md-button class="md-raised stripButton" :disabled="!isPublished" data-testid="franja.mapa" @click="openMap">
				<md-icon>map</md-icon> Ver en el mapa
			</md-button>
		</div>
		<div class="strip">
			<md-menu v-if="datasets.length > 1" md-size="auto" md-align-trigger class="datasetMenu">
				<md-button md-menu-trigger class="datasetButton" data-testid="franja.dataset" aria-label="Elegir el dataset">
					<md-icon>table_chart</md-icon>
					<span class="datasetCaption">{{ currentCaption }}</span>
					<md-icon>arrow_drop_down</md-icon>
				</md-button>
				<md-menu-content class="datasetMenuContent">
					<md-menu-item v-for="dataset in datasets" :key="dataset.properties.Id" @click="openDataset(dataset)">
						<span class="datasetOption" :class="{ currentDataset: isCurrent(dataset) }">
							{{ captionOf(dataset) }}
							<span v-if="!dataset.properties.Geocoded" class="datasetNote">Sin georreferenciar</span>
						</span>
					</md-menu-item>
				</md-menu-content>
			</md-menu>
			<md-button v-else-if="datasets.length === 1" class="datasetButton" data-testid="franja.dataset" @click="openDataset(datasets[0])">
				<md-icon>table_chart</md-icon>
				<span class="datasetCaption">{{ captionOf(datasets[0]) }}</span>
			</md-button>
			<span v-else class="datasetCaption noDatasets">Sin datasets</span>
			<mp-row-menu v-if="Work.CanEdit()" icon="add_circle_outline" label="Agregar un dataset" :items="newDatasetItems" />
		</div>
	</div>
</template>

<script>
import arr from '@/common/framework/arr';
import { compareDatasets } from '@/backoffice/classes/DatasetOrder';

/** En pantallas angostas reemplaza a la barra lateral: publicación, y dataset en edición. */
export default {
	name: 'WorkStrips',
	computed: {
		Work() {
			return window.Context.CurrentWork;
		},
		isPublished() {
			return this.Work.properties.Metadata.LastOnline !== null;
		},
		datasets() {
			return arr.SortCopy(this.Work.Datasets, compareDatasets);
		},
		currentCaption() {
			const current = this.datasets.find(this.isCurrent);
			if (current) {
				return this.captionOf(current);
			}
			return 'Datasets (' + this.datasets.length + ')';
		},
		newDatasetItems() {
			return [
				{ caption: 'Nuevo dataset', onClick: this.createDataset },
				{ caption: 'Subir archivo', onClick: this.uploadFile }
			];
		}
	},
	methods: {
		pathOfWork() {
			return '/cartographies/' + this.Work.properties.Id;
		},
		pathOfDataset(dataset) {
			return this.pathOfWork() + '/datasets/' + dataset.properties.Id;
		},
		isCurrent(dataset) {
			return String(dataset.properties.Id) === String(this.$route.params.datasetId);
		},
		captionOf(dataset) {
			return dataset.properties.Caption || '(Sin título)';
		},
		openDataset(dataset) {
			if (!this.isCurrent(dataset)) {
				this.$router.push(this.pathOfDataset(dataset) + '/data');
			}
		},
		createDataset() {
			const path = this.pathOfWork() + '/newDataset';
			if (this.$route.path !== path) {
				this.$router.push(path);
			}
		},
		// La publicación y la importación las resuelve Sidebar, que sigue montada aunque no se vea.
		uploadFile() {
			window.openUpload();
		},
		publish() {
			window.openPublish();
		},
		openMap() {
			window.open(this.Work.PublicUrl(), this.Work.PreviewTableTarget());
		}
	}
};
</script>

<style scoped>
.workStrips {
	position: absolute;
	z-index: 11;
	top: 52px;
	left: 0;
	right: 0;
	height: 96px;
	background-color: #ffffff;
}

.strip {
	display: flex;
	align-items: center;
	height: 48px;
	padding: 0 8px;
	border-bottom: 1px solid #e7e7e7;
}

.stripButton {
	flex: 1 1 0;
	min-width: 0;
	margin: 0 4px;
	text-transform: none;
}

.stripButton.md-primary .md-icon {
	color: inherit !important;
}

.datasetMenu,
.noDatasets {
	flex: 1 1 auto;
	min-width: 0;
}

.datasetButton {
	flex: 1 1 auto;
	width: 100%;
	min-width: 0;
	margin: 0;
	text-align: left;
	text-transform: none;
}

.datasetButton ::v-deep .md-ripple {
	justify-content: flex-start;
}

.datasetButton ::v-deep .md-button-content {
	display: flex;
	align-items: center;
	gap: 8px;
	min-width: 0;
	max-width: 100%;
}

.datasetButton .md-icon {
	flex: none;
	margin: 0;
}

.datasetCaption {
	overflow: hidden;
	font-size: 15px;
	text-overflow: ellipsis;
	white-space: nowrap;
}

.noDatasets {
	padding-left: 8px;
	color: #777777;
}

.currentDataset {
	font-weight: 700;
}

.datasetOption {
	white-space: normal;
}

.datasetNote {
	display: block;
	color: #9a6700;
	font-size: 12px;
	font-weight: 400;
}
</style>
