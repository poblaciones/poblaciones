<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>

		<div v-if="statistics" class="md-layout-item md-size-100">
			<p v-if="statistics.Month === null">Todavía no hay uso registrado.</p>
			<template v-else>
				<div class="monthSelector">
					<mp-select label="Mes" :list="statistics.Months" listKey="Month" listCaption="Month" :modelKey="true"
						v-model="month"></mp-select>
				</div>
				<md-tabs v-scrollable-tabs :md-active-tab="'tab-0'">
					<md-tab v-for="(tab, position) in tabs" :id="'tab-' + position" :key="tab.caption" :md-label="tab.caption">
						<div v-for="table in tab.tables" :key="table.key">
							<div class="md-subheading">{{ table.title }}</div>
							<mp-grid :items="rowsOf(table)" :columns="table.columns" :pageSize="20" emptyMessage="Sin datos en este mes." />
						</div>
						<p v-if="tab.caption === 'Videos y videografías'" class="md-helper-text">
							El tráfico se estima con lo que informa el reproductor. El valor exacto figura en los registros del servidor web.
						</p>
					</md-tab>
				</md-tabs>
				<p class="md-helper-text">No se cuentan las visitas de quienes administran el sitio.</p>
			</template>
		</div>
	</div>
</template>

<script>
import { TABS } from './usageTables';

export default {
	name: 'Statistics',
	data() {
		return {
			statistics: null,
			month: null,
			tabs: TABS
		};
	},
	watch: {
		month(value) {
			if (this.statistics && value !== this.statistics.Month) {
				this.loadData(value);
			}
		}
	},
	mounted() {
		this.loadData(null);
	},
	methods: {
		loadData(month) {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo estadísticas', window.Db, window.Db.GetStatistics, month).then(function (statistics) {
				loc.statistics = statistics;
				loc.month = statistics.Month;
			});
		},
		rowsOf(table) {
			return this.statistics[table.key].map((row, position) => {
				let shown = row;
				if (table.row) {
					shown = table.row(row);
				}
				return Object.assign({ Id: position + 1 }, shown);
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.monthSelector {
		width: 200px;
	}
</style>
