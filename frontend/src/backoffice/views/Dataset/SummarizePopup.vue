<template>
	<div v-if="Dataset">
		<invoker ref="invoker"></invoker>
		<stepper ref="stepper"></stepper>
		<md-dialog :md-active.sync="openDialog">
			<md-dialog-title>Sumarizar dataset</md-dialog-title>
			<md-dialog-content>
				<p>
					La sumarización genera un nuevo dataset con los valores agrupados por un nivel geográfico
					superior (por ejemplo, de escuelas a departamentos), lo georreferencia y le crea indicadores
					equivalentes a los del dataset actual.
				</p>
				<mp-select :canEdit="true" :list="geographies" listGrouping="RootCaption" :model-key="true" :allowNull="true"
									 label="Geografía" :helper="geographyHelper"
									 v-model="geographyId" :render="formatGeography" />
				<p class="listTitle">Variables a sumarizar:</p>
				<div class="listBox">
					<md-checkbox v-for="column in sumColumns" :key="column.Id" v-model="included[column.Id]" class="md-primary listItem">
						{{ formatColumn(column) }}
					</md-checkbox>
					<md-checkbox v-if="offersQuantity" v-model="includeQuantity" class="md-primary listItem">
						[n - Cantidad]
					</md-checkbox>
				</div>
				<md-checkbox v-model="allSelected" class="md-primary selectAll">Seleccionar todas ({{ selectedCount }}/{{ totalCount }})</md-checkbox>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="openDialog = false">Cancelar</md-button>
				<md-button class="md-primary" :disabled="!canAccept" @click="accept">Aceptar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';
import LevelGenerator from '@/backoffice/classes/LevelGenerator';
import SummarizeRules from '@/backoffice/classes/SummarizeRules';

export default {
	name: 'SummarizePopup',
	data() {
		return {
			openDialog: false,
			geographies: [],
			geographyId: null,
			included: {},
			includeQuantity: false,
			sourceId: null,
			targetId: null,
			groupsCreated: null,
			levelsResult: null,
			sourceCaption: ''
		};
	},
	computed: {
		Dataset() {
			return window.Context.CurrentDataset;
		},
		Work() {
			return window.Context.CurrentWork;
		},
		sumColumns() {
			return SummarizeRules.GetSumColumns(this.Dataset.GetNumericColumns(), SummarizeRules.GetCoordinateColumnIds(this.Dataset));
		},
		selectedSumColumnIds() {
			var ret = [];
			for (var n = 0; n < this.sumColumns.length; n++) {
				if (this.included[this.sumColumns[n].Id]) {
					ret.push(this.sumColumns[n].Id);
				}
			}
			return ret;
		},
		// Los datasets de ubicaciones o formas pueden sumarizar además la cantidad de registros agrupados.
		offersQuantity() {
			return !SummarizeRules.IsByCodes(this.Dataset);
		},
		totalCount() {
			var ret = this.sumColumns.length;
			if (this.offersQuantity) {
				ret++;
			}
			return ret;
		},
		selectedCount() {
			var ret = this.selectedSumColumnIds.length;
			if (this.offersQuantity && this.includeQuantity) {
				ret++;
			}
			return ret;
		},
		allSelected: {
			get() {
				var hasItems = this.sumColumns.length > 0 || this.offersQuantity;
				var quantityReady = !this.offersQuantity || this.includeQuantity;
				return hasItems && quantityReady && this.selectedSumColumnIds.length === this.sumColumns.length;
			},
			set(value) {
				var included = {};
				for (var n = 0; n < this.sumColumns.length; n++) {
					included[this.sumColumns[n].Id] = value;
				}
				this.included = included;
				this.includeQuantity = value && this.offersQuantity;
			}
		},
		geographyHelper() {
			if (SummarizeRules.IsByCodes(this.Dataset)) {
				return 'Nivel superior de la jerarquía de la geografía del dataset';
			}
			return 'Nivel al que pertenecen los registros, según su ubicación';
		},
		canAccept() {
			var hasQuantity = this.offersQuantity && this.includeQuantity;
			return this.geographyId !== null && (this.selectedSumColumnIds.length > 0 || hasQuantity);
		}
	},
	methods: {
		show() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo información del dataset', this.Dataset, this.Dataset.EnsureColumnsAndExec).then(function () {
				window.Context.Geographies.GetAll(function (data) {
					loc.prepare(data);
				});
			});
		},
		prepare(geographies) {
			var included = {};
			for (var n = 0; n < this.sumColumns.length; n++) {
				included[this.sumColumns[n].Id] = false;
			}
			this.included = included;
			this.includeQuantity = this.offersQuantity;
			this.geographies = SummarizeRules.GetCandidateGeographies(this.Dataset, geographies);
			this.geographyId = SummarizeRules.DefaultGeographyId(this.Dataset, geographies);
			this.openDialog = true;
		},
		formatColumn(column) {
			return f.formatColumn(column);
		},
		formatGeography(geography) {
			if (geography === null) {
				return '';
			}
			return geography.Caption + ' (' + geography.Revision + ')';
		},
		accept() {
			this.openDialog = false;
			this.run();
		},
		// Tres fases sobre un mismo stepper: sumarización en servidor, georreferenciación y creación de indicadores en cliente.
		async run() {
			var stepper = this.$refs.stepper;
			var source = this.Dataset;
			this.sourceId = source.properties.Id;
			this.sourceCaption = source.properties.Caption;
			stepper.useClose = false;
			stepper.clientSteps = [];

			stepper.startUrl = source.GetStartSummarizeUrl();
			stepper.stepUrl = source.GetStepSummarizeUrl();
			var quantityFlag = '0';
			if (this.offersQuantity && this.includeQuantity) {
				quantityFlag = '1';
			}
			stepper.args = { k: this.sourceId, c: this.selectedSumColumnIds.join(','), a: this.geographyId, q: quantityFlag };
			stepper.setTitle('Sumarizando dataset (1/3)');
			await stepper.Start();
			this.groupsCreated = JSON.parse(stepper.result);
			this.targetId = this.groupsCreated.datasetId;

			stepper.startUrl = source.GetMultiGeoreferenceByCodesUrl();
			stepper.stepUrl = source.GetStepMultiGeoreferenceUrl();
			stepper.args = { k: this.targetId, startA: this.geographyId, startC: this.groupsCreated.codeColumnId,
											endA: null, endC: null, s: '0', r: 1 };
			stepper.setTitle('Georreferenciando (2/3)');
			await stepper.Start();
			if (!SummarizeRules.IsGeoreferenceSuccessful(stepper.step)) {
				await this.stopByGeoreferenceFailure();
				return;
			}

			stepper.startUrl = '';
			stepper.args = [];
			stepper.clientSteps = [{ status: 'Creando indicadores', container: this, do: this.createIndicators },
														{ status: 'Abriendo el dataset', container: this, do: this.openTarget }];
			stepper.useClose = true;
			stepper.setTitle('Creando indicadores (3/3)');
			await stepper.Start();
		},
		// El dataset generado se conserva para que el usuario pueda revisarlo.
		async stopByGeoreferenceFailure() {
			var stepper = this.$refs.stepper;
			stepper.useClose = true;
			await this.focusTarget('/georeference');
			stepper.error = 'La georreferenciación del dataset sumarizado no pudo completarse. ' +
				'El dataset generado se conservó en la cartografía para que pueda revisarlo.';
		},
		openTarget() {
			return this.focusTarget('');
		},
		async focusTarget(subPath) {
			await window.Db.RebindCurrentWork();
			window.Db.BindDataset(this.targetId);
			var work = window.Context.CurrentWork;
			this.$router.push({ path: '/cartographies/' + work.properties.Id + '/datasets/' + this.targetId + subPath });
		},
		async createIndicators() {
			await window.Db.RebindCurrentWork();
			var work = window.Context.CurrentWork;
			var source = work.GetActiveDatasetById(this.sourceId);
			var target = work.GetActiveDatasetById(this.targetId);
			await source.EnsureColumnsAndExec();
			await target.EnsureColumnsAndExec();
			await this.linkMultilevel(source, target);
			var generator = new LevelGenerator(target);
			this.levelsResult = await generator.SummarizeLevels(source, this.groupsCreated.quantityColumnId > 0);
			await this.addExtraIndicators(target);
		},
		// Agrega el indicador de cantidad (orígenes de ubicaciones o formas) o, si no se trasladó ninguno, el conteo por defecto.
		async addExtraIndicators(target) {
			var quantityColumnId = this.groupsCreated.quantityColumnId;
			var addDefaultCount = quantityColumnId === 0 && this.levelsResult.created.length === 0;
			if (quantityColumnId > 0 || addDefaultCount) {
				await target.AddSummarizeIndicators(quantityColumnId, addDefaultCount, this.sourceCaption, this.sourceId);
			}
		},
		// Los niveles de un mismo indicador solo pueden convivir en datasets vinculados como multinivel.
		linkMultilevel(source, target) {
			if (source.properties.MultilevelMatrix === null) {
				source.AcquireMultilevelMatrix();
			}
			target.properties.MultilevelMatrix = source.properties.MultilevelMatrix;
			return source.UpdateMultilevelMatrix(source.properties.Id, source.properties.MultilevelMatrix,
																					target.properties.Id, target.properties.MultilevelMatrix);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
.listTitle {
	margin-bottom: 4px;
}
.listBox {
	border: 1px solid #b5b5b5;
	background-color: #fff;
	max-height: 220px;
	min-height: 60px;
	overflow-y: auto;
	padding: 2px 8px;
	display: flex;
	flex-direction: column;
}
.listItem {
	margin: 2px 0 !important;
	font-size: 13px;
}
.selectAll {
	margin: 10px 0 0 0 !important;
	font-size: 13px;
}
</style>
