<template>
	<div>
		<invoker ref="invoker"></invoker>
		<template v-if="overview">
			<p v-if="!overview.IsLoaded">Todavía no se cargaron las definiciones. Se cargan en «Estado».</p>
			<template v-else>
				<p class="explanation">
					«Ver diferencias» compone de nuevo las videografías guardadas e informa qué cambiaría, sin guardarlo.
					«Actualizar» aplica esos cambios, crea las videografías que faltan y genera sus carátulas. No es
					obligatorio: cada una se compone o actualiza cuando alguien la pide. Puede tardar.
				</p>

				<md-button class="md-raised" :disabled="isRunning" @click="showDifferences">Ver diferencias</md-button>
				<md-button class="md-raised md-primary" :disabled="!canUpdate" @click="update">Actualizar</md-button>
				<p v-if="result" role="status">{{ result }}</p>

				<div v-if="isRunning" class="waiting" role="status">
					<md-progress-spinner md-mode="indeterminate" :md-diameter="40"></md-progress-spinner>
					<span>{{ progress }}</span>
				</div>
				<table v-else-if="rows.length > 0" class="report">
					<thead>
						<tr><th>Tema</th><th>Sin cambios</th><th>Cambian cifras</th><th>Cambia el contenido</th><th>Se retiran</th></tr>
					</thead>
					<tbody>
						<tr v-for="row in rows" :key="row.Topic">
							<td>{{ row.Topic }}</td><td>{{ row.iguales }}</td><td>{{ row.cifras }}</td><td>{{ row.contenido }}</td><td>{{ row.retiradas }}</td>
						</tr>
					</tbody>
				</table>

				<Covers ref="covers" :disabled="isRunning" />
			</template>
		</template>
	</div>
</template>

<script>
import { countChanges, describePending, describeReport } from '@/studio/classes/videographyTexts';
import Covers from './Covers.vue';

export default {
	name: 'Update',
	components: { Covers },
	data() {
		return { overview: null, report: null, progress: '', isRunning: false, differences: null, isUpdated: false };
	},
	computed: {
		rows() {
			if (this.report === null) {
				return [];
			}
			return describeReport(this.report, this.overview.Topics);
		},
		canUpdate() {
			if (this.isRunning || this.differences === null) {
				return false;
			}
			return this.differences > 0 || this.overview.PlacesWithoutAny > 0;
		},
		result() {
			if (this.isUpdated) {
				return 'Videografías actualizadas.';
			}
			if (this.differences === null) {
				return '';
			}
			return describePending(this.differences, this.overview.PlacesWithoutAny);
		}
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo', window.Db, window.Db.GetVideographyOverview).then(function (overview) {
			loc.overview = overview;
		});
	},
	methods: {
		async showDifferences() {
			this.start();
			this.report = null;
			try {
				const report = await this.recalculate(false);
				this.overview = await window.Db.GetVideographyOverview();
				this.report = report;
				this.differences = countChanges(report);
			} finally {
				this.isRunning = false;
			}
		},
		async update() {
			if (!window.confirm('¿Actualizar las videografías guardadas y crear las que faltan?')) {
				return;
			}
			const changes = this.differences;
			this.start();
			try {
				if (changes > 0) {
					this.report = await this.recalculate(true);
				}
				await this.complete();
				this.overview = await window.Db.GetVideographyOverview();
				this.isUpdated = true;
			} finally {
				this.isRunning = false;
			}
			await this.$refs.covers.generate();
		},
		start() {
			this.isRunning = true;
			this.isUpdated = false;
			this.differences = null;
			this.progress = 'Procesando…';
		},
		/** Recorre por tramos las videografías guardadas y devuelve el informe completo. */
		async recalculate(apply) {
			let report = null;
			do {
				const step = await window.Db.RecalculateVideographies(report, apply);
				report = step.Report;
				this.progress = 'Procesando ' + step.Total + ' videografías…';
			} while (!report.done);
			return report;
		},
		/** Recorre por tramos los lugares y compone las videografías que les faltan. */
		async complete() {
			let after = 0;
			let processed = 0;
			let step = null;
			do {
				step = await window.Db.CompleteVideographies(after);
				after = step.AfterPlaceId;
				processed += step.Processed;
				this.progress = 'Lugares revisados: ' + processed + ' de ' + step.Total + '…';
			} while (!step.Done);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.explanation {
		max-width: 760px;
	}

	.md-subheading {
		margin-top: 32px;
	}

	.waiting {
		display: flex;
		align-items: center;
		gap: 12px;
		padding: 16px 0;
	}

	.report td, .report th {
		padding: 4px 12px;
		text-align: left;
	}
</style>
