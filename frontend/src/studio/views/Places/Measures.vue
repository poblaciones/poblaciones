<template>
	<div>
		<invoker ref="invoker"></invoker>
		<measure-popup ref="measurePopup" :topics="topics" :measures="measures" @completed="loadData"></measure-popup>
		<sources-popup ref="sourcesPopup" @completed="loadData"></sources-popup>

		<md-button @click="createNew">
			<md-icon>add_circle_outline</md-icon>
			Nueva medida
		</md-button>
		<mp-grid :items="rows" :columns="columns" :actions="actions" :rowClick="onClick" :pageSize="null" canDelete
						 entityName="medida" emptyMessage="No hay medidas." @itemDelete="onDelete" />
	</div>
</template>

<script>
import MeasurePopup from './MeasurePopup';
import SourcesPopup from './SourcesPopup';

export default {
	name: 'Measures',
	components: { MeasurePopup, SourcesPopup },
	data() {
		return { measures: [], topics: [] };
	},
	computed: {
		rows() {
			return this.measures.map(function (measure) {
				let proposals = '';
				if (Number(measure.Proposals) > 0) {
					proposals = measure.Proposals + ' a confirmar';
				}
				return Object.assign({ ProposalsText: proposals }, measure);
			});
		},
		columns() {
			return [
				{ property: 'MetricGroupCaption', caption: 'Tema' },
				{ property: 'Caption', caption: 'Medida' },
				{ property: 'MetricCaption', caption: 'Indicador' },
				{ property: 'ProposalsText', caption: 'Propuestas' }
			];
		},
		actions() {
			var loc = this;
			return [
				{ icon: 'grid_on', caption: 'Variables por edición', onClick: function (grid, measure) { loc.$refs.sourcesPopup.show(measure); } }
			];
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo medidas', window.Db, window.Db.GetMeasures).then(function (result) {
				loc.measures = result.Measures;
				loc.topics = result.Topics;
				loc.openFromAddress();
			});
		},
		// Desde «Inicio» se llega con la medida que tiene propuestas.
		openFromAddress() {
			const id = this.$route.query.id;
			const measure = this.measures.find((item) => String(item.Id) === String(id));
			if (measure) {
				this.$router.replace({ path: '/places', query: { section: 'measures' } });
				this.$refs.sourcesPopup.show(measure);
			}
		},
		createNew() {
			this.$refs.measurePopup.show({
				Id: 0, MetricId: null, MetricCaption: '', MeasureKey: '', Caption: '', Unit: '', Kind: 'P', RatioMeasureId: null,
				MetricGroupId: null, Chart: 'F', SortOrder: 0,
				Categories: [{ Id: 0, Caption: '', TableCaption: '', SearchCaption: '' }]
			});
		},
		onClick(grid, measure) {
			this.$refs.measurePopup.show(measure);
		},
		onDelete(measure) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeleteMeasure, measure).then(function () {
				loc.loadData();
			});
		}
	}
};
</script>
