<template>
	<div class='md-layout md-gutter'>
		<invoker ref="invoker"></invoker>
		<div class='md-layout-item md-size-35 md-small-size-100'>
			<mp-select :canEdit="Work.CanEdit()" :list="Dataset.Columns"
								 :model-key="true" label="Variable" helper="Variable que contiene los códigos geográficos"
								 v-model="value.codes" :render="formatColumn" />
		</div>
		<div class='md-layout-item md-size-35 md-small-size-100'>
			<mp-select :canEdit="Work.CanEdit()" :list="geographies" listGrouping="RootCaption"
								 :model-key="true" label="Geografía" helper="Nivel para georreferenciar"
								 v-model="value.geographyId" :render="formatGeography" />
		</div>
		<div class='md-layout-item md-size-30 md-small-size-100' style="padding-top: 12px;">
			<md-button @click="valuesOnClick(value.geographyId)" :disabled="valuesDisabled(value.geographyId)">
				<md-icon>ballot</md-icon>
				Consultar valores
			</md-button>
		</div>
		<ValuesPopup v-if="valuesPopupReset" ref="valuesPopup"></ValuesPopup>
	</div>
</template>
<script>

import ValuesPopup from './../ValuesPopup.vue';
import ErrorsPopup from './ErrorsPopup.vue';
import f from '@/backoffice/classes/Formatter';
import GeographyOrder from '@/backoffice/classes/GeographyOrder';

export default {
	name: 'CodesSelection',
	components: {
		ValuesPopup,
	},
	computed: {
		Dataset() {
			return window.Context.CurrentDataset;
		},
		Work() {
			return window.Context.CurrentWork;
		},

	},
	mounted() {
		var loc = this;
		window.Context.Geographies.GetAll(function(data) {
			// Los ordena para el combo
			var sorted = GeographyOrder.SortCopies(data);
			loc.geographies = sorted;
			});
	},
	props: {
		value: { type: Object }
	},
	data() {
		return {
			geographies: [],
			valuesPopupReset: false,
		};
	},
	methods: {
		valuesDisabled(geographyId) {
			return geographyId === null;
		},
		formatColumn(column) {
			return f.formatColumn(column);
		},
		formatGeography(geography) {
			if (geography === null) {
				return '';
			} else {
				return geography.Caption + ' (' + geography.Revision + ')';
			}
		},
		ResolveRootCaptions(list) {
			return GeographyOrder.ResolveRootCaptions(list);
		},
		valuesOnClick(geographyId) {
			// abre popup con los valores de esa geografía
			var loc = this;
			// Obtiene los valores
      this.$refs.invoker.doMessage('Obteniendo valores', this.Work,
													this.Work.GetGeographyItems, geographyId).then(
														function(values) {
															loc.valuesPopupReset = true;
															loc.$nextTick(() => {
																loc.$refs.valuesPopup.showGeographyValues(values, loc.destroyCallback);
															});
														});
		},
		destroyCallback() {
			this.valuesPopupReset = false;
		},

	},
};
</script>


<style rel='stylesheet/scss' lang='scss' scoped>

	.mp-subtitle {
		color: #448aff !important;
		-webkit-text-fill-color: #448aff !important;
		padding-bottom: 8px;
		padding-top: 10px;
		border-top: 1px solid #a9c9ff;
		margin-left: 10px !important;
		padding-left: 2px !important;
	}
</style>

