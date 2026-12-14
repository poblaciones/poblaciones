<template>
	<div class="variableDetail">
		<mp-collapse>
			<div v-show="detailVisible">
				<metricChart v-if="usesChart" :metric="metric" :variable="variable" />
				<metricValues :metric="metric" :variable="variable" />
			</div>
		</mp-collapse>
		<div v-if="slotVisible" class="detailSlot" :class="{ 'detailSlot--followed': followed }">
			<slot></slot>
		</div>
	</div>
</template>

<script>
import metricValues from './metricValues';
import metricChart from './metricChart';
import MpCollapse from '@/map/components/controls/mpCollapse';

// Detalle de una variable en el panel de resumen: gráfico, valores por categoría y, en la ranura, lo que el
// padre agregue debajo (el ranking). Lo usan la variable activa del indicador y cada variable agregada con una
// trama múltiple, cada una con su propia capa.
export default {
	name: 'variable',
	components: {
		metricValues,
		metricChart,
		MpCollapse
	},
	props: {
		metric: { type: Object, required: true },
		variable: { type: Object, required: true },
		detailVisible: { type: Boolean, default: true },
		slotVisible: { type: Boolean, default: true },
		// Debajo hay la fila de otra variable: el contenido de la ranura necesita un espacio inferior.
		followed: { type: Boolean, default: false },
	},
	computed: {
		usesChart() {
			return window.Use.UseCharts && this.metric.ShowChart == 1 && this.metric.useChart();
		},
	},
};
</script>

<style scoped>
.variableDetail
{
	display: flow-root;
	padding-left: 10px;
	padding-right: 10px;
}
.detailSlot--followed
{
	padding-bottom: 12px;
}
</style>
