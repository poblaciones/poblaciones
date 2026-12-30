<template>
	<NotFoundPage v-if="hasFailed" />
	<div v-else-if="data" class="ct-wrap ct-section ct-with-suggestions">
		<div>
			<PlaceBreadcrumb :steps="data.Breadcrumb" :edition="data.Edition" :latest-edition="latestEdition" link-last />
			<h1 class="ct-list-title">
				{{ data.Container.Caption }}:
				<select :value="data.LevelSlug" aria-label="Tipo de lugar" @change="chooseLevel($event.target.value)">
					<option v-for="level in data.Levels" :key="level.Slug" :value="level.Slug">{{ level.Caption }}</option>
				</select>
			</h1>
			<EditionPicker :editions="data.Editions" :edition="data.Edition" @choose="chooseEdition" />
			<DataTable :columns="columns" :rows="rows" :file-name="fileName" :source-text="sourceText"
				:initial-rows="50" />
			<SourceList :sources="data.Sources" />
		</div>
		<Suggestions page="placeList" :id="data.Container.Id" />
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { placePath, placeListPath, absoluteServerUrl } from '../classes/paths';
import Suggestions from '../components/Suggestions.vue';
import PlaceBreadcrumb from '../components/PlaceBreadcrumb.vue';
import EditionPicker from '../components/EditionPicker.vue';
import DataTable from '../components/DataTable.vue';
import SourceList from '../components/SourceList.vue';
import NotFoundPage from './NotFoundPage.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'PlaceListPage',
	components: { DataLoading, Suggestions, PlaceBreadcrumb, EditionPicker, DataTable, SourceList, NotFoundPage },
	mixins: [pageTitle],
	data() {
		return {
			level: this.$route.params.level,
			containerId: this.$route.params.id,
			requestedEdition: this.$route.params.edition || null,
			data: null,
			hasFailed: false
		};
	},
	computed: {
		title() {
			if (!this.data) {
				return '';
			}
			return this.levelCaption + ' de ' + this.data.Container.Caption;
		},
		levelCaption() {
			return this.data.Levels.find((level) => level.Slug === this.data.LevelSlug).Caption;
		},
		// El más reciente es el último de la lista.
		latestEdition() {
			return this.data.Editions[this.data.Editions.length - 1].Edition;
		},
		columns() {
			const columns = [{ caption: 'Lugar', type: 'text' }];
			this.data.Columns.forEach(function (column) {
				let type = 'number';
				if (column.IsPercentage) {
					type = 'percent';
				}
				columns.push({ caption: column.Caption, type: type, decimals: 0 });
			});
			return columns;
		},
		rows() {
			return this.data.Rows.map((row) => ({
				id: row.Id,
				link: placePath(row.Id, this.data.Edition, this.latestEdition),
				cells: [row.Caption].concat(row.Values)
			}));
		},
		fileName() {
			return this.levelCaption + ' de ' + this.data.Container.Caption + ' ' + this.data.Edition;
		},
		sourceText() {
			return 'Fuente: ' + this.data.Sources.map((source) => source.Citation + '. ' + absoluteServerUrl(source.Url)).join('; ');
		}
	},
	created() {
		Api.getPlaceList(this.level, this.containerId, this.requestedEdition).then((data) => {
			this.data = data;
		}).catch((error) => {
			this.hasFailed = true;
			throw error;
		});
	},
	methods: {
		chooseLevel(slug) {
			this.$router.push(placeListPath(slug, this.containerId, this.data.Edition, this.latestEdition));
		},
		chooseEdition(edition) {
			this.$router.push(placeListPath(this.level, this.containerId, edition, this.latestEdition));
		}
	}
};
</script>
