<template>
	<div>
		<invoker ref="invoker"></invoker>
		<template v-if="overview">
			<template v-if="!overview.IsLoaded">
				<p>Todavía no se cargaron las definiciones (textos, indicadores, plantillas y estilos).</p>
				<md-button class="md-raised md-primary" @click="importDefinitions">Cargar las definiciones iniciales</md-button>
				<p v-if="skipped.length > 0" role="status">Delimitaciones omitidas por no tener nivel de lugar: {{ skipped.join(', ') }}.</p>
			</template>
			<template v-else>
				<p>Videografías guardadas: {{ overview.Stored }}.</p>
				<p v-if="overview.PendingReview" class="warning">
					La última publicación cambiaba más del 20 % de las videografías de algún tema y no se aplicó.
					Revise el informe de la simulación antes de confirmar.
				</p>

				<div class="md-subheading">Recalcular</div>
				<p>La simulación compone de nuevo las videografías guardadas e informa los cambios sin guardarlos.</p>
				<md-button class="md-raised" :disabled="isRunning" @click="recalculate(false)">Simular</md-button>
				<md-button class="md-raised md-primary" :disabled="isRunning" @click="recalculate(true)">Aplicar</md-button>
				<p v-if="progress" role="status">{{ progress }}</p>
				<table v-if="rows.length > 0" class="report">
					<thead>
						<tr><th>Tema</th><th>Sin cambios</th><th>Cambian cifras</th><th>Cambia el contenido</th><th>Se retiran</th></tr>
					</thead>
					<tbody>
						<tr v-for="row in rows" :key="row.Topic">
							<td>{{ row.Topic }}</td><td>{{ row.iguales }}</td><td>{{ row.cifras }}</td><td>{{ row.contenido }}</td><td>{{ row.retiradas }}</td>
						</tr>
					</tbody>
				</table>

				<div class="md-subheading">Textos propuestos</div>
				<p>Incorpora, como propuestas a revisar, las frases nuevas que trae la versión instalada.</p>
				<md-button class="md-raised" @click="importProposals">Incorporar</md-button>
				<p v-if="added !== null" role="status">Textos propuestos agregados: {{ added }}.</p>

				<div class="md-subheading">Voz</div>
				<p>
					Piezas grabadas en el servidor: {{ overview.Voice.Pieces }}.
					<template v-if="overview.Voice.LastSync">Última sincronización: {{ overview.Voice.LastSync }}.</template>
					<template v-else>Todavía no hubo sincronizaciones.</template>
				</p>
			</template>
		</template>
	</div>
</template>

<script>
import { describeReport } from '@/studio/classes/videographyTexts';

export default {
	name: 'Overview',
	data() {
		return { overview: null, skipped: [], added: null, report: null, progress: '', isRunning: false };
	},
	computed: {
		rows() {
			if (this.report === null) {
				return [];
			}
			return describeReport(this.report, this.overview.Topics);
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo', window.Db, window.Db.GetVideographyOverview).then(function (overview) {
				loc.overview = overview;
			});
		},
		importDefinitions() {
			var loc = this;
			this.$refs.invoker.doMessage('Cargando definiciones', window.Db, window.Db.ImportVideographyDefinitions).then(function (result) {
				loc.skipped = result.Skipped;
				loc.loadData();
			});
		},
		importProposals() {
			var loc = this;
			this.$refs.invoker.doMessage('Incorporando', window.Db, window.Db.ImportVideographyProposals).then(function (result) {
				loc.added = result.Added;
			});
		},
		async recalculate(apply) {
			if (apply && !window.confirm('¿Aplicar los cambios a las videografías guardadas?')) {
				return;
			}
			this.isRunning = true;
			this.report = null;
			let report = null;
			try {
				do {
					const step = await window.Db.RecalculateVideographies(report, apply);
					report = step.Report;
					this.report = report;
					this.progress = 'Procesando ' + step.Total + ' videografías…';
				} while (!report.done);
				this.progress = 'Simulación terminada.';
				if (apply) {
					this.progress = 'Cambios aplicados.';
					this.loadData();
				}
			} finally {
				this.isRunning = false;
			}
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.warning {
		color: #9a5b00;
	}

	.report td, .report th {
		padding: 4px 12px;
		text-align: left;
	}
</style>
