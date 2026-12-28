<template>
	<div>
		<invoker ref="invoker"></invoker>
		<cell-popup ref="cellPopup" @completed="onCellSaved"></cell-popup>
		<md-dialog v-if="measure" class="sourcesDialog" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>{{ measure.Caption }}: variables por edición</md-dialog-title>
			<md-dialog-content>
				<p v-if="hasProposals">
					Las casillas resaltadas son propuestas del sistema y no se muestran hasta confirmarlas.
					<md-button class="md-primary" @click="confirmProposals">Confirmar todas</md-button>
				</p>
				<p v-if="versions.length === 0">El indicador no tiene ediciones publicadas.</p>
				<table v-else class="sources">
					<thead>
						<tr>
							<th>Categoría</th>
							<th v-for="version in versions" :key="version.Id">{{ version.Edition }}<br><small>{{ version.WorkCaption }}</small></th>
						</tr>
					</thead>
					<tbody>
						<tr v-for="category in measure.Categories" :key="category.Id">
							<th>{{ category.Caption || measure.Caption }}</th>
							<td v-for="version in versions" :key="version.Id" :class="{ proposed: isProposed(category, version) }">
								<button type="button" @click="editCell(category, version)">{{ describe(category, version) }}</button>
							</td>
						</tr>
						<tr>
							<th>No comparable</th>
							<td v-for="version in versions" :key="version.Id">
								<template v-if="sourcesOfVersion(version).length > 0">
									<md-checkbox :model="isExcluded(version)" :value="true" class="md-primary"
															 @change="toggleExclusion(version, !isExcluded(version))">Excluir</md-checkbox>
									<small>{{ exclusionReason(version) }}</small>
								</template>
							</td>
						</tr>
					</tbody>
				</table>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cerrar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import CellPopup from './CellPopup';

export default {
	name: 'SourcesPopup',
	components: { CellPopup },
	data() {
		return { activateEdit: false, measure: null, versions: [], sources: [] };
	},
	computed: {
		hasProposals() {
			return this.sources.some((source) => source.Status === 'P');
		}
	},
	methods: {
		show(measure) {
			this.measure = measure;
			this.versions = [];
			this.sources = [];
			this.activateEdit = true;
			this.loadData();
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo variables', window.Db, window.Db.GetMeasureSources, this.measure.Id).then(function (result) {
				loc.versions = result.Versions;
				loc.sources = result.Sources;
			});
		},
		onCellSaved() {
			this.loadData();
			this.$emit('completed');
		},
		sourcesOf(category, version) {
			return this.sources.filter((source) => source.CategoryId === category.Id && source.VersionId === version.Id);
		},
		sourcesOfVersion(version) {
			return this.sources.filter((source) => source.VersionId === version.Id);
		},
		describe(category, version) {
			const sources = this.sourcesOf(category, version);
			if (sources.length === 0) {
				return 'Sin variable';
			}
			let text = '';
			sources.forEach(function (source) {
				const variable = version.Variables.find((item) => item.Id === source.VariableId);
				let caption = 'Variable de otro nivel';
				if (variable) {
					caption = variable.Caption;
				}
				if (Number(source.Factor) < 0) {
					text += ' − ' + caption;
				} else if (text === '') {
					text = caption;
				} else {
					text += ' + ' + caption;
				}
			});
			if (Number(sources[0].IsComplement)) {
				return 'total − ' + text;
			}
			return text;
		},
		isProposed(category, version) {
			return this.sourcesOf(category, version).some((source) => source.Status === 'P');
		},
		isExcluded(version) {
			return this.sourcesOfVersion(version).some((source) => !!Number(source.IsExcluded));
		},
		exclusionReason(version) {
			const source = this.sourcesOfVersion(version).find((item) => !!Number(item.IsExcluded));
			if (source) {
				return source.ExclusionReason;
			}
			return '';
		},
		editCell(category, version) {
			this.$refs.cellPopup.show(this.measure, category, version, this.sourcesOf(category, version));
		},
		toggleExclusion(version, isExcluded) {
			const exclusion = { measureId: this.measure.Id, versionId: version.Id, excluded: 0 };
			if (isExcluded) {
				const reason = window.prompt('¿Por qué la edición ' + version.Edition + ' no es comparable?');
				if (reason !== null) {
					exclusion.excluded = 1;
					exclusion.reason = reason;
					this.saveExclusion(exclusion);
				}
			} else {
				this.saveExclusion(exclusion);
			}
		},
		saveExclusion(exclusion) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.SetMeasureExclusion, exclusion).then(function () {
				loc.loadData();
			});
		},
		confirmProposals() {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.ConfirmMeasureProposals, this.measure.Id).then(function () {
				loc.onCellSaved();
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.sourcesDialog {
		min-width: 80vw;
	}

	.sources {
		border-collapse: collapse;
	}

	.sources th,
	.sources td {
		border: 1px solid #ddd;
		padding: 6px 10px;
		text-align: left;
		vertical-align: top;
	}

	.sources button {
		border: 0;
		background: none;
		cursor: pointer;
		text-align: left;
	}

	.proposed {
		background: #fff3c4;
	}
</style>
