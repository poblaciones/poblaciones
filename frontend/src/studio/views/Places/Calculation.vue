<template>
	<div>
		<invoker ref="invoker"></invoker>
		<stepper ref="stepper" title="Calculando lugares"></stepper>
		<p>
			La búsqueda compara lo calculado con los datos publicados, sin modificar nada.
			Corresponde usarla después de publicar, de cambiar niveles o medidas, o en una instalación nueva.
		</p>
		<md-button class="md-raised md-primary" @click="search">Buscar desactualizados</md-button>
		<template v-if="status">
			<p v-if="!status.RecommendedMode" role="status">Está todo al día.</p>
			<template v-else>
				<ul role="status">
					<li v-for="line in statusLines" :key="line">{{ line }}</li>
				</ul>
				<p v-if="status.RecommendedMode === 'all'">Se van a registrar los lugares y calcular todos sus valores y siluetas. Puede demorar.</p>
				<p v-else>Se van a calcular solo las ediciones de la lista.</p>
				<md-button class="md-raised md-primary" @click="calculate(status.RecommendedMode)">Actualizar</md-button>
			</template>
		</template>
		<p v-if="changedValues !== null" role="status">Valores que cambiaron: {{ changedValues }}.</p>

		<div class="md-subheading">Recálculo forzado</div>
		<p>Solo para rehacer algo que la búsqueda da por actualizado, por ejemplo ante una cifra que no coincide.</p>
		<md-button class="md-raised" @click="calculate('all')">Recalcular todo</md-button>
		<div class="oneMeasure">
			<mp-select label="Medida" :list="measures" :modelKey="true" v-model="measureId"></mp-select>
			<md-button class="md-raised" :disabled="!measureId" @click="calculate('measure')">Recalcular la medida</md-button>
		</div>
	</div>
</template>

<script>
import Stepper from '@/backoffice/components/Stepper';
import { describeCalculationStatus } from '@/studio/classes/calculationStatus';

export default {
	name: 'Calculation',
	components: { Stepper },
	data() {
		return { measures: [], measureId: null, changedValues: null, status: null };
	},
	computed: {
		statusLines() {
			return describeCalculationStatus(this.status);
		}
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo medidas', window.Db, window.Db.GetMeasures).then(function (result) {
			loc.measures = result.Measures;
		});
	},
	methods: {
		search() {
			var loc = this;
			this.changedValues = null;
			this.$refs.invoker.doMessage('Buscando', window.Db, window.Db.GetPlaceCalculationStatus).then(function (status) {
				loc.status = status;
			});
		},
		calculate(mode) {
			const stepper = this.$refs.stepper;
			const args = { m: mode };
			if (mode === 'measure') {
				args.measure = this.measureId;
			}
			this.changedValues = null;
			this.status = null;
			stepper.startUrl = window.host + '/services/studio/StartPlaceCalculation';
			stepper.stepUrl = window.host + '/services/studio/StepPlaceCalculation';
			stepper.args = args;
			var loc = this;
			stepper.Start().then(function () {
				if (stepper.result) {
					loc.changedValues = stepper.result.ChangedValues;
				}
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.oneMeasure {
		display: flex;
		align-items: center;
		gap: 12px;
		max-width: 620px;
		margin-top: 16px;
	}
</style>
