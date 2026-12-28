<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="measure" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Medida</md-dialog-title>
			<md-dialog-content>
				<search-picker :key="'picker' + editionNumber" label="Indicador" searchMethod="SearchMetrics" detailProperty="Editions"
											 :selectedCaption="measure.MetricCaption" @choose="chooseMetric" />
				<div class="md-layout md-gutter">
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre" :maxlength="120" v-model="measure.Caption" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre estable" :maxlength="40" v-model="measure.MeasureKey" helper="Por ejemplo: hogares_con_cloaca" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Qué se cuenta" :maxlength="60" v-model="measure.Unit" helper="hogares, personas, escuelas" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-select :key="'topic' + editionNumber" label="Tema" :list="topics" :modelKey="true" v-model="measure.MetricGroupId"></mp-select>
					</div>
					<div class="md-layout-item md-size-50">
						<mp-select :key="'kind' + editionNumber" label="Clase" :list="kinds" :modelKey="true" v-model="measure.Kind"></mp-select>
					</div>
					<div class="md-layout-item md-size-50">
						<mp-select :key="'chart' + editionNumber" label="En la ficha" :list="charts" :modelKey="true" v-model="chart"></mp-select>
					</div>
					<div v-if="measure.Kind === 'R'" class="md-layout-item md-size-50">
						<mp-select :key="'ratio' + editionNumber" label="Medida que se divide" :list="ratioOptions" :modelKey="true"
											 v-model="measure.RatioMeasureId"></mp-select>
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Orden dentro del tema" v-model="measure.SortOrder" />
					</div>
				</div>

				<div class="md-subheading">Categorías</div>
				<div v-for="(category, index) in measure.Categories" :key="index" class="category">
					<mp-simple-text label="Nombre" :maxlength="60" v-model="category.Caption" />
					<mp-simple-text label="Columna en las tablas" :maxlength="60" v-model="category.TableCaption" />
					<mp-simple-text label="Cifra en el buscador" :maxlength="120" v-model="category.SearchCaption" />
					<md-button class="md-icon-button" title="Quitar" :disabled="measure.Categories.length === 1" @click="removeCategory(index)">
						<md-icon>delete</md-icon>
					</md-button>
				</div>
				<md-button @click="addCategory">
					<md-icon>add_circle_outline</md-icon>
					Agregar categoría
				</md-button>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';
import SearchPicker from './SearchPicker';

// «No se muestra» se guarda como nulo.
const NOT_SHOWN = '-';

export default {
	name: 'MeasurePopup',
	components: { SearchPicker },
	props: {
		topics: { type: Array, required: true },
		measures: { type: Array, required: true }
	},
	data() {
		return {
			activateEdit: false,
			measure: null,
			chart: NOT_SHOWN,
			editionNumber: 0,
			kinds: [
				{ Id: 'P', Caption: 'Proporción' },
				{ Id: 'T', Caption: 'Total' },
				{ Id: 'C', Caption: 'Conteo de ubicaciones' },
				{ Id: 'R', Caption: 'Total de otra medida por ubicación' }
			],
			charts: [
				{ Id: 'B', Caption: 'Barras de composición' },
				{ Id: 'F', Caption: 'Filas comparadas' },
				{ Id: 'H', Caption: 'Cabecera' },
				{ Id: NOT_SHOWN, Caption: 'No se muestra' }
			]
		};
	},
	computed: {
		ratioOptions() {
			return this.measures.filter((item) => item.Id !== this.measure.Id && item.Kind === 'T');
		}
	},
	methods: {
		show(measure) {
			this.measure = f.clone(measure);
			this.chart = measure.Chart || NOT_SHOWN;
			this.editionNumber++;
			this.activateEdit = true;
		},
		chooseMetric(metric) {
			this.measure.MetricId = metric.Id;
			this.measure.MetricCaption = metric.Caption;
		},
		addCategory() {
			this.measure.Categories.push({ Id: 0, Caption: '', TableCaption: '', SearchCaption: '' });
		},
		removeCategory(index) {
			this.measure.Categories.splice(index, 1);
		},
		save() {
			var loc = this;
			const measure = Object.assign({}, this.measure, { Chart: this.chart });
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateMeasure, measure).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.category {
		display: flex;
		align-items: center;
		gap: 8px;
	}
</style>
