<template>
	<div>
		<invoker ref="invoker"></invoker>
		<search-picker label="Lugar" searchMethod="SearchPlacesToCheck" detailProperty="LevelCaption" :selectedCaption="placeCaption"
									 @choose="check" />
		<p v-if="rows && rows.length === 0">No hay medidas con fuentes confirmadas para comparar.</p>
		<template v-else-if="rows">
			<p v-if="differences === 0">Sin diferencias con el visor.</p>
			<p v-else class="warning">Filas con diferencias: {{ differences }}.</p>
			<table class="check">
				<thead>
					<tr>
						<th>Medida</th><th>Categoría</th><th>Edición</th><th>Calculado</th><th>Visor</th>
					</tr>
				</thead>
				<tbody>
					<tr v-for="(row, index) in rows" :key="index" :class="{ differs: row.Differs }">
						<td>{{ row.Measure }}</td>
						<td>{{ row.Category }}</td>
						<td>{{ row.Edition }}</td>
						<td>{{ write(row.Computed, row.ComputedTotal) }}</td>
						<td>{{ write(row.Viewer, row.ViewerTotal) }}</td>
					</tr>
				</tbody>
			</table>
		</template>
	</div>
</template>

<script>
import SearchPicker from './SearchPicker';

export default {
	name: 'PlaceCheck',
	components: { SearchPicker },
	data() {
		return { placeCaption: '', rows: null };
	},
	computed: {
		differences() {
			return this.rows.filter((row) => row.Differs).length;
		}
	},
	methods: {
		check(place) {
			var loc = this;
			this.placeCaption = place.Caption;
			this.rows = null;
			this.$refs.invoker.doMessage('Comprobando', window.Db, window.Db.CheckPlace, place.Id).then(function (result) {
				loc.rows = result.Rows;
			});
		},
		write(value, total) {
			if (value === null) {
				return 'No se muestra';
			}
			const text = Number(value).toLocaleString('es');
			if (total === null) {
				return text;
			}
			return text + ' de ' + Number(total).toLocaleString('es');
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.check {
		border-collapse: collapse;
	}

	.check th,
	.check td {
		border: 1px solid #ddd;
		padding: 4px 10px;
		text-align: left;
	}

	.differs {
		background: #ffe0e0;
	}

	.warning {
		color: #c62828;
	}
</style>
