<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>

		<div v-if="usage" class="md-layout-item md-size-100">
			<p v-if="usage.Month === null">Todavía no hay reproducciones registradas.</p>
			<template v-else>
				<div class="monthSelector">
					<mp-select label="Mes" :list="usage.Months" listKey="Month" listCaption="Month" :modelKey="true"
										 v-model="month"></mp-select>
				</div>
				<p v-if="totals">
					{{ totals.Plays }} reproducciones. Tráfico estimado: {{ sizeText(totals.Bytes) }}.
				</p>
				<mp-grid :items="videos" :columns="columns" :pageSize="50" emptyMessage="Sin reproducciones en este mes." />
				<p class="md-helper-text">
					El tráfico se estima con lo que informa el reproductor. El valor exacto figura en los registros del servidor web.
				</p>
			</template>
		</div>
	</div>
</template>

<script>
import { formatBytes } from '../../classes/fileReading';

export default {
	name: 'Statistics',
	data() {
		return {
			usage: null,
			month: null
		};
	},
	computed: {
		videos() {
			return this.usage.Videos.map(function (video) {
				return {
					Id: Number(video.Id),
					Caption: video.Caption,
					Plays: Number(video.Plays),
					Halves: Number(video.Halves),
					Ends: Number(video.Ends),
					Bytes: Number(video.Bytes)
				};
			});
		},
		totals() {
			return this.usage.Months.find((item) => item.Month === this.usage.Month);
		},
		columns() {
			return [
				{ property: 'Caption', caption: 'Video' },
				{ property: 'Plays', caption: 'Reproducciones', sortType: 'number' },
				{ property: 'Halves', caption: 'Hasta la mitad', sortType: 'number' },
				{ property: 'Ends', caption: 'Hasta el final', sortType: 'number' },
				{ property: 'Bytes', caption: 'Tráfico estimado', sortType: 'number', value: function (video) { return formatBytes(video.Bytes); } }
			];
		}
	},
	watch: {
		month(value) {
			if (this.usage && value !== this.usage.Month) {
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
			this.$refs.invoker.doMessage('Obteniendo estadísticas', window.Db, window.Db.GetVideoUsage, month).then(function (usage) {
				loc.usage = usage;
				loc.month = usage.Month;
			});
		},
		sizeText(bytes) {
			return formatBytes(Number(bytes));
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.monthSelector {
		width: 200px;
	}
</style>
