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
				<p>Desactualizadas: {{ overview.Expired }}. Lugares sin videografías: {{ overview.PlacesWithoutAny }}.</p>

				<div class="md-subheading">Frases propuestas</div>
				<p>
					Poblaciones trae un conjunto de frases para las videografías. Una versión nueva del sitio puede sumar frases
					que todavía no están cargadas: «Incorporar» las agrega como propuestas, para aprobarlas o retirarlas en
					«Frases», sin modificar las existentes.
				</p>
				<md-button class="md-raised" @click="importProposals">Incorporar</md-button>
				<p v-if="added !== null" role="status">Frases propuestas agregadas: {{ added }}.</p>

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
export default {
	name: 'Overview',
	data() {
		return { overview: null, skipped: [], added: null };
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
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.md-subheading {
		margin-top: 32px;
	}
</style>
