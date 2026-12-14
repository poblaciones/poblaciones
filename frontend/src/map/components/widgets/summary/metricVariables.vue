<template>
	<div class="variablesBlock">
		<div v-for="(variable, index) in level.Variables" :key="variable.Id" class="variableBlock" :class="rowClass(index)">
			<div v-if="showsVariable(variable)" v-show="isRowVisible(index)"
					 class="variableRow hand" :class="rowStateClass(index)" @click="clickVariable(index)">
				<span v-if="usesTitleRows" class="variableStripe" :style="stripeStyle(variable, index)"></span>
				{{ variableName(variable) }} {{ divider(variable) }}<span v-if="isActive(index)" style="padding-left: 1px;">{{ variable.Asterisk }}</span>
				<span v-if="isActive(index)" @click.stop="toggleVariable()" class='hand exp-hiddable-inline'>
					<chevron-down-icon v-if="version.LabelsCollapsed"
														 title="Mostrar categorías" />
					<chevron-up-icon v-else title="Ocultar categorías" />
				</span>
				<span v-else-if="usesTitleRows" class="exp-hiddable-inline">
					<chevron-down-icon title="Mostrar variable" />
				</span>
			</div>
			<mp-collapse>
				<variable v-show="isActive(index)" :metric="metric" :variable="variable" :detailVisible="isDetailVisible(index)"
									:slotVisible="isActive(index)" :followed="isFollowedByVariable(index)">
					<slot></slot>
				</variable>
			</mp-collapse>
		</div>
		<template v-if="usesMenu">
			<groupMemberVariable v-for="(member, n) in members" :key="member.uid" :member="member" :clipping="clipping"
													 :followed="n < members.length - 1" />
		</template>
		<div v-if="ownsSelectedLevel && hasComparableVariables && hasNonComparableVariables" class="coverageBox" style="padding: 12px 0px 0px 0px">
			<sup>+</sup> {{ hiddenLegend }}
		</div>
	</div>
</template>

<script>
import Variable from './variable';
import GroupMemberVariable from './groupMemberVariable';
import VariableCaption from './variableCaption';
import VariableChoice from '@/map/classes/VariableChoice';
import MpCollapse from '@/map/components/controls/mpCollapse';
import ChevronDownIcon from 'vue-material-design-icons/ChevronDown.vue';
import ChevronUpIcon from 'vue-material-design-icons/ChevronUp.vue';
// https://materialdesignicons.com/cdn/1.9.32/

export default {
	name: 'metricVariables',
	props: {
		metric: { type: Object, required: true },
		fixedLevel: { type: Object, default: null },
		// Capas de las otras variables mostradas con una trama múltiple (ver MetricGroups).
		members: { type: Array, default: function () { return []; } },
		clipping: { type: Object, default: null },
	},
	components: {
		Variable,
		GroupMemberVariable,
		MpCollapse,
		ChevronDownIcon,
		ChevronUpIcon
	},
	computed: {
		version() {
			return this.metric.SelectedVersion();
		},
		// Con varias variables en un mismo nivel se eligen desde el menú de variableSelector y acá se muestra la fila de
		// la elegida (y las de las agregadas). Con ubicaciones o zonas aparte, las variables se siguen listando.
		usesMenu() {
			return VariableChoice.UsesMenu(this.metric, this.fixedLevel, this.level);
		},
		// Salvo con ubicaciones o zonas aparte, las filas de variables son títulos sin el realce de activa.
		usesTitleRows() {
			return !this.fixedLevel && !this.metric.HasSeparateBottomLevel();
		},
		hasActiveVariable() {
			return VariableChoice.HasActive(this.metric, this.level);
		},
		// Variable cuya fila se muestra con el menú: la activa o, deseleccionada, la última que lo fue.
		displayedIndex() {
			return VariableChoice.DisplayedIndex(this.metric, this.fixedLevel, this.level);
		},
		level() {
			return VariableChoice.LevelOf(this.metric, this.fixedLevel);
		},
		Embedded() {
			return window.Embedded;
		},
		// Con dos bloques, la leyenda de variables ocultas corresponde solo al que muestra el nivel elegido.
		ownsSelectedLevel() {
			return this.metric.SelectedLevel() === this.level;
		},
		hasSingleUnnamedVariable() {
			return this.level.Variables.length === 1 && this.level.Variables[0].Name === '';
		},
		useComparer() {
			return window.Use.UseCompareSeries && this.metric.properties.Comparable && this.metric.properties.Versions.length > 1;
		},
		hiddenLegend() {
			var c = this.metric.getNonComparableVariables().length;
			if (c == 1) {
				return "Una variable oculta por no poseer series de comparación.";
			} else {
				return c + " variables ocultas por no poseer series de comparación.";
			}
		},
		hasNonComparableVariables() {
			return this.metric.hasNonComparableVariables();
		},
		hasComparableVariables() {
			return this.metric.hasComparableVariables();
		}
	},
	methods: {
		getArrow() {
			if(!this.version.LabelsCollapsed) {
				return 'fas fa-caret-down';
			} else {
				return 'fas fa-caret-left';
			}
		},
		getArrowMaterial() {
			if(!this.version.LabelsCollapsed) {
				return 'keyboard_arrow_up';
			} else {
				return 'keyboard_arrow_down';
			}
		},
		// Las ubicaciones aparte se ofrecen completas salvo que alguna de sus variables se pueda comparar.
		// Indica si debajo del detalle de la variable se ve la fila de otra variable: en ese caso el contenido
		// del detalle (el ranking) necesita un espacio inferior. El bloque de ubicaciones aparte va siempre
		// antes del principal.
		isFollowedByVariable(index) {
			if (this.fixedLevel) {
				return true;
			}
			if (this.usesMenu) {
				return this.members.length > 0;
			}
			for (var n = index + 1; n < this.level.Variables.length; n++) {
				if (this.showsVariable(this.level.Variables[n]) && this.isRowVisible(n)) {
					return true;
				}
			}
			return false;
		},
		showsVariable(variable) {
			return VariableChoice.Shows(this.metric, this.fixedLevel, this.level, variable);
		},
		variableName(variable) {
			if (this.isLocationsBlockWithGenericVariable(variable)) {
				return this.locationsBlockTitle();
			}
			return VariableCaption.Name(variable);
		},
		// En el bloque de ubicaciones aparte, una única variable sin nombre o llamada "Total" no dice nada
		// del contenido: la fila se rotula con el tipo de elementos del nivel.
		isLocationsBlockWithGenericVariable(variable) {
			if (!this.fixedLevel || this.level.Variables.length !== 1) {
				return false;
			}
			var name = String(variable.Name || '').trim().toLowerCase();
			return name === '' || name === 'total';
		},
		locationsBlockTitle() {
			if (this.level.Dataset.Type === 'S') {
				return 'Zonas';
			}
			return 'Ubicaciones';
		},
		// Una única variable sin nombre no necesita fila, salvo que el nivel
		// de ubicaciones esté aparte: ahí la fila es lo que permite alternar
		// entre ubicaciones y niveles agregados.
		isRowVisible(index) {
			if (this.hasSingleUnnamedVariable && !this.metric.HasSeparateBottomLevel()) {
				return false;
			}
			if (this.Embedded.Readonly) {
				return this.isActive(index);
			}
			if (this.usesMenu) {
				return index === this.displayedIndex;
			}
			return true;
		},
		// Con filas de título, ninguna lleva el realce de activa: la deseleccionada se ve apagada y sin detalle.
		rowStateClass(index) {
			if (this.usesTitleRows) {
				if (this.isActive(index)) {
					return 'variableRow--title';
				}
				return 'variableRow--title variableRow--off';
			}
			if (this.isActive(index)) {
				return 'active';
			}
			return '';
		},
		rowClass(index) {
			if (this.isActive(index) && this.level.SelectedVariableIndex === index) {
				return '';
			} else {
				return 'exp-hiddable-block';
			}
		},
		divider(variable) {
			return VariableCaption.Divider(variable);
		},
		isDetailVisible(index) {
			return !this.version.LabelsCollapsed && this.isActive(index);
		},
		isActive(index) {
			return this.metric.SelectedLevel() == this.level &&
				(index === this.level.SelectedVariableIndex);
		},
		clickVariable(index) {
			VariableChoice.Click(this.metric, this.fixedLevel, this.level, index, this.members.length > 0);
			this.$emit('variableChanged');
		},
		stripeStyle(variable, index) {
			return VariableChoice.StripeStyle(this.metric, variable, !this.isActive(index));
		},
		toggleVariable() {
			this.version.LabelsCollapsed = !this.version.LabelsCollapsed;
		},
	},
}; //
</script>

<style scoped>

.fa-left
{
	text-align: left;
	width: 12px;
	vertical-align: baseline;
}
.fasVariable
{
	font-size: 12px;
  vertical-align: top;
  padding-top: 4px;
  margin-right: 2px;
}
</style>
