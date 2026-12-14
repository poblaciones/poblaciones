<template>
	<div class="variableBlock">
		<div class="variableRow variableRow--title memberRow"
				 :class="{ 'memberRow--unavailable': !variable, 'variableRow--off': member.IsOff }" :title="rowTitle" @click="toggleOff">
			<span v-if="variable" class="variableStripe" :style="stripeStyle"></span>
			{{ caption }}
			<span v-if="variable && !member.IsOff" class="hand exp-hiddable-inline" @click.stop="toggleDetail">
				<chevron-down-icon v-if="member.SelectedVersion().LabelsCollapsed" title="Mostrar categorías" />
				<chevron-up-icon v-else title="Ocultar categorías" />
			</span>
		</div>
		<variable v-if="variable" :metric="member" :variable="variable" :detailVisible="detailVisible"
							:slotVisible="rankingVisible" :followed="followed">
			<mp-collapse>
				<div v-if="rankingVisible" class="rankingBox">
					<Ranking :metric="member" :clipping="clipping" />
				</div>
			</mp-collapse>
		</variable>
	</div>
</template>

<script>
import Variable from './variable';
import Ranking from './ranking';
import VariableCaption from './variableCaption';
import MetricGroups from '@/map/classes/MetricGroups';
import VariableChoice from '@/map/classes/VariableChoice';
import MpCollapse from '@/map/components/controls/mpCollapse';
import ChevronDownIcon from 'vue-material-design-icons/ChevronDown.vue';
import ChevronUpIcon from 'vue-material-design-icons/ChevronUp.vue';

// Fila de una variable agregada con una trama múltiple, debajo de la elegida del indicador y con su mismo aspecto.
// Su capa (el miembro) tiene su propio resumen y su propio ranking.
export default {
	name: 'groupMemberVariable',
	components: {
		Variable,
		Ranking,
		MpCollapse,
		ChevronDownIcon,
		ChevronUpIcon
	},
	props: {
		member: { type: Object, required: true },
		clipping: { type: Object, default: null },
		followed: { type: Boolean, default: false },
	},
	computed: {
		Embedded() {
			return window.Embedded;
		},
		variable() {
			return this.member.SelectedVariable();
		},
		caption() {
			if (this.variable) {
				return VariableCaption.Name(this.variable) + ' ' + VariableCaption.Divider(this.variable);
			}
			return MetricGroups.VariableNameOf(this.member);
		},
		rowTitle() {
			if (this.variable) {
				return '';
			}
			return 'Sin datos en este nivel';
		},
		stripeStyle() {
			return VariableChoice.StripeStyle(this.member, this.variable, this.member.IsOff);
		},
		detailVisible() {
			return !this.member.IsOff && !this.member.SelectedVersion().LabelsCollapsed;
		},
		rankingVisible() {
			return !this.member.IsOff && this.member.ShowRanking && this.member.useRankings();
		},
	},
	methods: {
		// Presionar el título apaga o vuelve a mostrar solo esta variable en el mapa.
		toggleOff() {
			if (!this.variable) {
				return;
			}
			window.SegMap.Metrics.ToggleMemberOff(this.member);
		},
		// Cada variable colapsa por su cuenta: la agregada guarda su propio estado, independiente del de la elegida.
		toggleDetail() {
			var version = this.member.SelectedVersion();
			version.LabelsCollapsed = !version.LabelsCollapsed;
		},
	},
};
</script>

<style scoped>
.memberRow
{
	cursor: pointer;
}
.memberRow--unavailable
{
	cursor: default;
	color: #a5a5a5;
}
.rankingBox
{
	padding: 16px 0px 0px 0px;
}
</style>
