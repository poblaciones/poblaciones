<template>
	<div>
		<invoker ref="invoker"></invoker>
		<calculated-metric-wizard ref="calculatedMetricWizard" />

		<level-popup ref="levelPopup"></level-popup>

		<metric-popup ref="metricPopup">
		</metric-popup>

		<variable-formula-popup ref="editVariableFormulaPopup">
		</variable-formula-popup>
		<variable-symbology-popup ref="editVariableSymbologyPopup">
		</variable-symbology-popup>
		<variable-options-popup ref="editVariableOptionsPopup">
		</variable-options-popup>

		<new-metric ref="newMetric">
		</new-metric>

		<pick-metric-version ref="pickMetricVersion" :list="unUsedWorkVersionsList" @onSelectMetricVersion="onCompleteLevel">
		</pick-metric-version>

		<div v-if="Work.CanEdit()" class="md-layout">
			<md-button @click="createNewMetric">
				<md-icon>add_circle_outline</md-icon>
				Agregar indicador
			</md-button>
			<md-button v-if="calculateEnabled()" @click="calculateNewMetricDistance">
				<md-icon>radar</md-icon>
				Rastreo
			</md-button>
			<md-button v-if="calculateEnabled()" @click="calculateNewMetricAreaCount">
				<md-icon>functions</md-icon>
				Conteo
			</md-button>
			<md-button @click="createNewLevel()" v-if="Dataset !== null && Dataset.properties.MultilevelMatrix !== null" :disabled="unUsedWorkVersionsList.length === 0">
				<md-icon>add_circle_outline</md-icon>
				Completar nivel
			</md-button>
			<md-button @click="levelDataset" v-if="canLevel">
				<md-icon>view_week</md-icon>
				Nivelar
			</md-button>
		</div>
		<div v-if="isTableReady && isNarrow">
			<div v-for="item in list" :key="item.Id" class="metricCard" :class="{ 'search-target': isSearchTarget(item) }">
				<div class="metricHeader">
					<div class="metricName">
						{{ item.MetricVersion.Metric.Caption }} ({{ item.MetricVersion.Caption }})
						<div v-if="Work.properties.Type === 'P'" class="metricGroup">{{ formatGroup(item.MetricVersion.Metric.MetricGroup) }}</div>
					</div>
					<mp-row-menu v-if="Work.CanEdit()" :items="metricMenu(item)" label="Acciones del indicador" />
				</div>
				<div v-for="variable in item.Variables" :key="variable.Id" class="metricVariable">
					<button type="button" class="variableFormula" :class="{ defaultVariable: variable.IsDefault && item.Variables.length > 1 }"
									@click="openVariableFormulaEdition(item, variable)">{{ formulaText(variable) }}</button>
					<mp-row-menu :items="variableMenu(item, variable)" label="Acciones de la variable" />
				</div>
			</div>
		</div>
		<div class="md-layout" v-else-if="isTableReady">
			<div class="md-layout-item">
				<md-table v-model="list" md-card="">
					<md-table-row slot="md-table-row" slot-scope="{ item }" md-alignment-top md-alignment-left-top
													:class="{ 'search-target': isSearchTarget(item) }">
						<md-table-cell class="selectable" md-label="Nombre" style="padding-right: 45px">
							<div style="padding-top: 11px; min-width: 130px">
								{{ item.MetricVersion.Metric.Caption }} ({{ item.MetricVersion.Caption }})
							</div>
							<template v-if="Work.CanEdit()">
								<md-button v-if="Work.CanEdit()" class="md-icon-button" @click="openEdition(item)">
									<md-icon>edit</md-icon>
									<md-tooltip md-direction="bottom">Cambiar el nombre {{ (Work.properties.Type === 'P' ? ', la categoría': '') }} o la edición</md-tooltip>
								</md-button>
								<md-button v-if="Work.CanEdit()" class="md-icon-button" @click="onDelete(item)">
									<md-icon>delete</md-icon>
									<md-tooltip md-direction="bottom">Eliminar indicador</md-tooltip>
								</md-button>
								<md-button class="md-icon-button" @click="createNewVariable(item)" style="position: absolute; right: 0px">
									<md-icon>add_circle_outline</md-icon>
									<md-tooltip md-direction="bottom">Agregar variable</md-tooltip>
								</md-button>
							</template>
						</md-table-cell>
						<md-table-cell v-if="Work.properties.Type === 'P'" class="selectable" md-label="Categoría">{{ formatGroup(item.MetricVersion.Metric.MetricGroup) }}</md-table-cell>
						<md-table-cell class="selectable"
													 style="vertical-align: top; max-width: 400px; min-width: 220px;" md-label="Fórmula">
							<md-list class="innerList">
								<md-list-item v-for="variable in item.Variables" style="display: -webkit-box"
															:key='variable.Id' :value='variable.Id'>
									<span :style="'font-size: 13px; white-space: normal; line-height: 2.5em;' + (variable.IsDefault && item.Variables.length > 1 ? 'font-weight: bold': '')">
										<span v-for="(seg, i) in formulaToSegments(variable)" :key="i">{{ seg.label }}<md-tooltip md-direction="bottom" v-if="seg.tooltip">{{ seg.tooltip }}</md-tooltip></span>
										<template v-if="variable.FilterValue !== null">
											(<span>{{ f.formatColumn(getFilterColumn(variable), true) }}
												<md-tooltip md-direction="bottom" v-if="f.formatColumnTooltip(getFilterColumn(variable))">
													{{  f.formatColumnTooltip(getFilterColumn(variable)) }}
												</md-tooltip>
											</span><span style="font-family: sans-serif;">{{ formatFilterOperator(variable) }}</span>{{ formatFilterValue(variable) }})
										</template>
									</span>
									<md-button class="md-icon-button" @click="openVariableFormulaEdition(item, variable)">
										<md-icon v-if="Work.CanEdit()">edit</md-icon>
										<md-icon v-else>remove_red_eye</md-icon>
										<md-tooltip md-direction="bottom">Fórmula</md-tooltip>
									</md-button>
								</md-list-item>
							</md-list>
						</md-table-cell>
						<md-table-cell md-label="Acciones" class="mpNoWrap">
							<md-list v-if="item.Variables.length > 0" class="innerList">
								<md-list-item v-for="variable in item.Variables" :key='variable.Id' :value='variable.Id'>
									<md-button class="md-icon-button" @click="openVariableSymbologyEdition(item, variable)">
										<md-icon>format_color_fill</md-icon>
										<md-tooltip md-direction="bottom">Simbología y coloreo</md-tooltip>
									</md-button>
									<md-button class="md-icon-button" @click="openVariableOptionsEdition(item, variable)">
										<md-icon>settings</md-icon>
										<md-tooltip md-direction="bottom">Opciones</md-tooltip>
									</md-button>
									<md-button v-if="Work.CanEdit() && item.Variables.length > 1" class="md-icon-button" @click="onDeleteVariable(item, variable)">
										<md-icon>delete</md-icon>
										<md-tooltip md-direction="bottom">Quitar variable</md-tooltip>
									</md-button>
									<md-button v-if="Work.CanEdit() && item.Variables.length > 1 && !isFirst(item, variable)" class="md-icon-button" @click="up(item, variable)">
										<md-icon>arrow_upward</md-icon>
										<md-tooltip md-direction="bottom">Subir una ubicación</md-tooltip>
									</md-button>
									<md-button v-if="Work.CanEdit() && item.Variables.length > 1 && !isLast(item, variable)" class="md-icon-button" @click="down(item, variable)">
										<md-icon>arrow_downward</md-icon>
										<md-tooltip md-direction="bottom">Bajar una ubicación</md-tooltip>
									</md-button>
								</md-list-item>
							</md-list>
						</md-table-cell>
					</md-table-row>
				</md-table>
			</div>
		</div>
	</div>
</template>
<script>
import Context from '@/backoffice/classes/Context';
import ScaleGenerator from '@/backoffice/classes/ScaleGenerator';
import MetricPopup from './MetricPopup.vue';
import VariableFormulaPopup from './VariableFormulaPopup.vue';
import VariableSymbologyPopup from './VariableSymbologyPopup.vue';
import VariableOptionsPopup from './VariableOptionsPopup.vue';
import CalculatedMetricWizard from '@/backoffice/views/Dataset/CalculatedWizard/CalculatedWizard.vue';
import NewMetric from './NewMetric.vue';
import PickMetricVersion from './PickMetricVersion.vue';
import f from '@/backoffice/classes/Formatter';
import LevelPopup from "@/backoffice/views/Dataset/LevelPopup";
import arr from '@/common/framework/arr';
import color from '@/common/framework/color';
import narrowScreen from '@/common/mixins/narrowScreen';
export default {
	name: 'MetricsTab',
	mixins: [narrowScreen],
	data() {
		return {
			unUsedWorkVersionsList: [],
		};
	},
	components: {
		MetricPopup,
		VariableFormulaPopup,
		VariableSymbologyPopup,
		VariableOptionsPopup,
		CalculatedMetricWizard,
		LevelPopup,
		NewMetric,
		PickMetricVersion,
	},
	mounted() {
		this.ReloadUnUsedMetricVersions();
		this.lastObservedWidth = 0;
		this.resizeObserver = new ResizeObserver(this.onRootResized);
		this.resizeObserver.observe(this.$el);
	},
	updated() {
		this.scheduleAlignment();
	},
	beforeDestroy() {
		this.resizeObserver.disconnect();
		cancelAnimationFrame(this.alignmentFrame);
	},
	computed: {
		Work() {
			return window.Context.CurrentWork;
		},
		Dataset() {
			return window.Context.CurrentDataset;
		},
		list() {
			return this.Dataset.MetricVersionLevels;
		},
		f() {
			return f;
		},
		isTableReady() {
			return !!(this.Dataset && this.list && this.Dataset.Columns);
		},
		canLevel() {
			if (!this.Dataset) {
				return false;
			}
			return this.Work.properties.Type === 'P' && this.list && this.list.length > 0;
		},
	},
	methods: {
		onRootResized(entries) {
			const width = entries[0].contentRect.width;
			if (width !== this.lastObservedWidth) {
				this.lastObservedWidth = width;
				this.scheduleAlignment();
			}
		},
		scheduleAlignment() {
			cancelAnimationFrame(this.alignmentFrame);
			this.alignmentFrame = requestAnimationFrame(this.alignRows);
		},
		alignRows() {
			const pairs = this.collectItemPairs();
			pairs.forEach(pair => {
				pair.formula.style.height = '';
				pair.actions.style.height = '';
			});
			const heights = pairs.map(pair => Math.max(
				pair.formula.getBoundingClientRect().height,
				pair.actions.getBoundingClientRect().height
			));
			pairs.forEach((pair, index) => {
				pair.formula.style.height = heights[index] + 'px';
				pair.actions.style.height = heights[index] + 'px';
			});
		},
		collectItemPairs() {
			const pairs = [];
			this.$el.querySelectorAll('tbody tr').forEach(row => {
				const lists = row.querySelectorAll('.innerList');
				if (lists.length === 2) {
					const formulaItems = lists[0].querySelectorAll(':scope > li');
					const actionItems = lists[1].querySelectorAll(':scope > li');
					for (let i = 0; i < formulaItems.length; i++) {
						pairs.push({ formula: formulaItems[i], actions: actionItems[i] });
					}
				}
			});
			return pairs;
		},
		metricMenu(item) {
			return [
				{ caption: 'Cambiar el nombre o la edición', onClick: () => this.openEdition(item) },
				{ caption: 'Agregar variable', onClick: () => this.createNewVariable(item) },
				{ caption: 'Eliminar indicador', onClick: () => this.onDelete(item) }
			];
		},
		variableMenu(item, variable) {
			const items = [
				{ caption: 'Fórmula', onClick: () => this.openVariableFormulaEdition(item, variable) },
				{ caption: 'Simbología y coloreo', onClick: () => this.openVariableSymbologyEdition(item, variable) },
				{ caption: 'Opciones', onClick: () => this.openVariableOptionsEdition(item, variable) }
			];
			if (this.Work.CanEdit() && item.Variables.length > 1) {
				if (!this.isFirst(item, variable)) {
					items.push({ caption: 'Subir una ubicación', onClick: () => this.up(item, variable) });
				}
				if (!this.isLast(item, variable)) {
					items.push({ caption: 'Bajar una ubicación', onClick: () => this.down(item, variable) });
				}
				items.push({ caption: 'Quitar variable', onClick: () => this.onDeleteVariable(item, variable) });
			}
			return items;
		},
		formulaText(variable) {
			const formula = this.formulaToSegments(variable).map(segment => segment.label).join('');
			if (variable.FilterValue === null) {
				return formula;
			}
			return formula + ' (' + f.formatColumn(this.getFilterColumn(variable), true) + this.formatFilterOperator(variable)
				+ this.formatFilterValue(variable) + ')';
		},
		isSearchTarget(item) {
			return String(item.Id) === this.$route.query.level;
		},
		scrollToSearchTarget() {
			var row = this.$el.querySelector('.search-target');
			if (row) {
				row.scrollIntoView({ block: 'center' });
			}
		},
		createNewMetric() {
			this.$refs.newMetric.show();
		},
		calculateEnabled() {
			return window.Context.Configuration.UseCalculated;
		},
		calculateNewMetricDistance() {
			if (!this.Dataset.properties.Geocoded) {
				alert('Para realizar un rastreo es necesario antes georreferenciar el dataset.');
				return;
			}
			this.$refs.calculatedMetricWizard.show(true);
		},
		calculateNewMetricAreaCount() {
			if (!this.Dataset.properties.Geocoded) {
				alert('Para definir un conteo es necesario antes georreferenciar el dataset.');
				return;
			}
			this.$refs.calculatedMetricWizard.show();
		},
		createNewLevel() {
			this.$refs.pickMetricVersion.show();
		},
		formulaToSegments(variable) {
			let segments = [];
			if (variable.IsGap) {
				const term1 = this.formulaTermToSegments(variable, 'Data', 'Normalization');
				const term2 = this.formulaTermToSegments(variable, 'GapData', 'GapNormalization');
				const hasNormalization = variable.Normalization !== null;
				if (hasNormalization && variable.NormalizationScale == 100) {
					segments = segments.concat(term2);
					segments.push({ label: ' - ', tooltip: null });
					segments = segments.concat(term1);
				} else {
					segments.push({ label: '(', tooltip: null });
					segments = segments.concat(term2);
					segments.push({ label: ' - ', tooltip: null });
					segments = segments.concat(term1);
					segments.push({ label: ') / ', tooltip: null });
					segments = segments.concat(term2);
					segments.push({ label: ' * 100', tooltip: null });
				}
			} else {
				segments = this.formulaTermToSegments(variable, 'Data', 'Normalization');
			}
			if (variable.Symbology.CutMode === 'V' && variable.Symbology.CutColumn !== null) {
				segments.push({ label: ' por ', tooltip: null });
				segments.push({
					label: f.formatColumn(variable.Symbology.CutColumn, true),
					tooltip: f.formatColumnTooltip(variable.Symbology.CutColumn) || null
				});
			}
			return segments;
		},
		formulaTermToSegments(variable, dataField, normalizationField) {
			const segments = [];
			if (variable.DataColumnIsCategorical) {
				segments.push({ label: 'Conteo', tooltip: null });
			} else {
				segments.push({
					label: this.Dataset.formatTwoColumnVariable(variable[dataField], variable[dataField + 'Column'], true),
					tooltip: this.Dataset.formatTwoColumnVariableTooltip(variable[dataField], variable[dataField + 'Column']) || null
				});
			}
			const normValue = variable[normalizationField];
			if (normValue !== null) {
				segments.push({ label: ' / ', tooltip: null });
				segments.push({
					label: this.Dataset.formatTwoColumnVariable(normValue, variable[normalizationField + 'Column'], true),
					tooltip: this.Dataset.formatTwoColumnVariableTooltip(normValue, variable[normalizationField + 'Column']) || null
				});
				const scale = variable.NormalizationScale;
				switch (scale) {
					case 100: segments.push({ label: ' * 100', tooltip: null }); break;
					case 1000: segments.push({ label: ' / 1.000', tooltip: null }); break;
					case 10000: segments.push({ label: ' / 10.000', tooltip: null }); break;
					case 100000: segments.push({ label: ' / 100.000', tooltip: null }); break;
					case 1000000: segments.push({ label: ' / 1.000.000', tooltip: null }); break;
				}
			}
			return segments;
		},
		formatGroup(item) {
			if (item === null || item === undefined) {
				return '-';
			} else {
				return item.Caption;
			}
		},
		getFilterColumn(variable) {
			if (variable.FilterValue !== null) {
				var filter = this.Dataset.parseFilter(variable);
				return filter.Column;
			} else {
				return null;
			}
		},
		formatFilterOperator(variable) {
			var filter = this.Dataset.parseFilter(variable);
			return filter.FormattedOperator;
		},
		formatFilterValue(variable) {
			var filter = this.Dataset.parseFilter(variable);
			return filter.FormattedValue;
		},
		onCompleteLevel(metricVersion) {
			this.$refs.invoker.doMessage('Completando nivel', this.Dataset.LevelGenerator, this.Dataset.LevelGenerator.CompleteLevel, metricVersion);
		},
		levelDataset() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo niveles', this.Dataset, this.Dataset.GetRelatedDatasets).then(function(datasets) {
				// se saca a sí mismo
				var i = arr.IndexById(datasets, loc.Dataset.properties.Id);
				arr.RemoveAt(datasets, i);
				loc.$refs.levelPopup.show(datasets);
			});
		},
		formatMultilevel(item) {
			if (item.MetricVersion.Multilevel) {
				return 'Sí';
			} else {
				return 'No';
			}
		},
		openEdition(item) {
			this.$refs.metricPopup.show(item);
		},
		onDelete(item) {
			this.$refs.invoker.message = 'Eliminando...';
			this.$refs.invoker.confirmDo('Eliminar indicador', 'El indicador seleccionado será eliminado',
				this.Dataset, this.Dataset.DeleteMetricVersionLevel, item);
		},
		// DE VARIABLES
		createNewVariable(item) {
			var loc = this;
			window.Context.Factory.GetCopy('Variable', function(data) {
				data.Values = [];
				var value = ScaleGenerator.CreateValue('Total', 1, color.GetRandomDefaultColor(), 1);
				data.Values.push(value);
				loc.openVariableFormulaEdition(item, data);
			});
		},
		isFirst(level, variable) {
			return level.Variables[0] === variable;
		},
		isLast(level, variable) {
			return level.Variables[level.Variables.length - 1] === variable;
		},
		up(level, variable) {
			this.$refs.invoker.doSave(this.Dataset, this.Dataset.MoveVariableUp, level, variable);
		},
		down(level, variable) {
			this.$refs.invoker.doSave(this.Dataset, this.Dataset.MoveVariableDown, level, variable);
		},
		openVariableFormulaEdition(item, variable) {
			this.$refs.editVariableFormulaPopup.show(item, variable);
		},
		openVariableSymbologyEdition(item, variable) {
			if (!this.Dataset.properties.Geocoded) {
				alert('Para definir la simbología del indicador es necesario antes georreferenciar el dataset.');
				return;
			}
			var loc = this;
			var open = function () {
				loc.$refs.editVariableSymbologyPopup.show(item, variable);
			};
			if (this.Dataset.ScaleGenerator.HasData(variable)) {
				open();
			} else {
				this.$refs.invoker.doMessage('Calculando distribuciones', this.Dataset.ScaleGenerator,
					this.Dataset.ScaleGenerator.GetColumnDistributions, variable).then(
						open);
			}
		},
		openVariableOptionsEdition(item, variable) {
			this.$refs.editVariableOptionsPopup.show(item, variable);
		},
		onDeleteVariable(item, variable) {
			this.$refs.invoker.message = 'Eliminando...';
			this.$refs.invoker.confirmDo('Eliminar variable', 'La variable seleccionada será quitada del indicador',
				this.Dataset, this.Dataset.DeleteVariable, item, variable);
		},
		filterNotMatched(data) {
			var ret = [];
			for(var n = 0; n < data.length; n++) {
				var version = data[n];
				if (this.hasMatchingMatrix(version) && this.containsCurrentDataset(version) === false) {
					ret.push(version);
				}
			}
			return ret;
		},
		hasMatchingMatrix(version) {
			for(var n = 0; n < version.Levels.length; n++) {
				if (version.Levels[n].MultilevelMatrix === this.Dataset.properties.MultilevelMatrix) {
					return true;
				}
			}
			return false;
		},
		containsCurrentDataset(version) {
			for(var n = 0; n < version.Levels.length; n++) {
				if (version.Levels[n].DatasetId === this.Dataset.properties.Id) {
					return true;
				}
			}
			return false;
		},
		ReloadUnUsedMetricVersions() {
			var loc = this;
			this.Work.MetricVersions.GetAll(function(data) {
				loc.unUsedWorkVersionsList = loc.filterNotMatched(data);
			});
		}
	},
	watch: {
		"Work.MetricVersions.list"() {
			this.ReloadUnUsedMetricVersions();
		},
		isTableReady: {
			immediate: true,
			handler(ready) {
				if (ready) {
					this.$nextTick(this.scrollToSearchTarget);
				}
			}
		}
	},
};
</script>
<style rel="stylesheet/scss" lang="scss" scoped>
.metricCard {
	margin-bottom: 10px;
	border: 1px solid #e0e0e0;
	border-radius: 6px;
	background-color: #ffffff;
}
.metricHeader,
.metricVariable {
	display: flex;
	align-items: center;
	min-height: 48px;
	padding-left: 12px;
}
.metricName {
	flex: 1 1 auto;
	min-width: 0;
	padding: 8px 0;
	font-weight: 500;
}
.metricGroup {
	color: #777777;
	font-size: 12px;
	font-weight: 400;
}
.metricVariable {
	border-top: 1px solid #eeeeee;
}
.variableFormula {
	flex: 1 1 auto;
	min-width: 0;
	padding: 10px 0;
	border: 0;
	background: none;
	color: inherit;
	font: inherit;
	font-size: 13px;
	text-align: left;
}
.defaultVariable {
	font-weight: 700;
}
.innerList {
	background-color: transparent;
	margin-left: -16px;
	margin-right: -16px;
}
/* La fila a la que llegó el buscador (query level) conserva el color un instante y se desvanece. */
.search-target .md-table-cell {
	animation: search-target-fade 4s ease-out;
}
@keyframes search-target-fade {
	0%, 60% {
		background-color: var(--mp-selected-hover);
	}
	100% {
		background-color: transparent;
	}
}
</style>
