<template>
	<div>
		<invoker ref="invoker"></invoker>
		<stepper ref="stepper" title="Calculando lugares"></stepper>
		<p>
			«Lo pendiente» recalcula las ediciones que cambiaron; si cambió algún nivel, recalcula todo.
			«Todo» vuelve a registrar los lugares, sus valores y sus siluetas, y puede demorar.
		</p>
		<md-button class="md-raised md-primary" @click="calculate('pending')">Lo pendiente</md-button>
		<md-button class="md-raised" @click="calculate('all')">Todo</md-button>
		<div class="oneMeasure">
			<mp-select label="Medida" :list="measures" :modelKey="true" v-model="measureId"></mp-select>
			<md-button class="md-raised" :disabled="!measureId" @click="calculate('measure')">Recalcular la medida</md-button>
		</div>
		<p v-if="changedValues !== null" role="status">Valores que cambiaron: {{ changedValues }}.</p>
	</div>
</template>

<script>
import Stepper from '@/backoffice/components/Stepper';

export default {
	name: 'Calculation',
	components: { Stepper },
	data() {
		return { measures: [], measureId: null, changedValues: null };
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo medidas', window.Db, window.Db.GetMeasures).then(function (result) {
			loc.measures = result.Measures;
		});
	},
	methods: {
		calculate(mode) {
			const stepper = this.$refs.stepper;
			const args = { m: mode };
			if (mode === 'measure') {
				args.measure = this.measureId;
			}
			this.changedValues = null;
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
