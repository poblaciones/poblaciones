<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>
		<page-popup ref="pagePopup" @completed="loadData" @history="openHistory"></page-popup>
		<history-popup ref="historyPopup" @completed="onRestored"></history-popup>

		<div class="md-layout-item md-size-100">
			<md-button @click="createNewPage">
				<md-icon>add_circle_outline</md-icon>
				<template v-if="contentType === 'N'">Nueva novedad</template>
				<template v-else>Nueva página</template>
			</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<mp-grid :items="pages"
							 :columns="columns"
							 :actions="actions"
							 :rowClick="onRowClick"
							 canDelete
							 :entityName="entityName"
							 emptyMessage="No hay elementos cargados."
							 @itemDelete="onDelete" />
		</div>
	</div>
</template>

<script>
import arr from '@/common/framework/arr';
import PagePopup from './PagePopup';
import HistoryPopup from '../../components/HistoryPopup';
import { formatDate, today } from '../../classes/fileReading';

export default {
	name: 'Pages',
	components: {
		PagePopup,
		HistoryPopup
	},
	props: {
		// 'N' para novedades y 'T' para páginas de texto.
		contentType: { type: String, required: true }
	},
	data() {
		return {
			pages: []
		};
	},
	computed: {
		entityName() {
			if (this.contentType === 'N') {
				return 'novedad';
			}
			return 'página';
		},
		columns() {
			return [
				{ property: 'Caption', caption: 'Título' },
				{ property: 'Date', caption: 'Fecha', value: function (page) { return formatDate(page.Date); } },
				{
					property: 'Status', caption: 'Estado', type: 'status', sortable: false,
					icon: function (page) {
						if (page.Status === 'P') {
							return 'public';
						}
						return 'edit_note';
					},
					tooltip: function (page) {
						if (page.Status === 'P') {
							return 'Publicada';
						}
						return 'Borrador';
					}
				}
			];
		},
		actions() {
			var loc = this;
			return [
				{ icon: 'edit', caption: 'Modificar', onClick: function (grid, page) { loc.openPage(page.Id); } },
				{ icon: 'history', caption: 'Cambios anteriores', onClick: function (grid, page) { loc.openHistory(page.Id); } }
			];
		}
	},
	mounted() {
		var loc = this;
		this.loadData().then(function () {
			if (loc.$route.query.id) {
				loc.openPage(Number(loc.$route.query.id));
			}
		});
	},
	methods: {
		loadData() {
			var loc = this;
			return this.$refs.invoker.doMessage('Obteniendo páginas', window.Db, window.Db.GetPages, this.contentType).then(function (pages) {
				loc.pages = pages.map(function (page) {
					return Object.assign({}, page, { Id: Number(page.Id) });
				});
			});
		},
		createNewPage() {
			this.$refs.pagePopup.show({
				Id: null, Type: this.contentType, Caption: '', Slug: '', Summary: '', Body: '', Image: null, ImageDescription: '',
				Status: 'D', Date: today(), WorkId: null, BoundaryId: null
			});
		},
		openPage(pageId) {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo página', window.Db, window.Db.GetPage, pageId).then(function (page) {
				loc.$refs.pagePopup.show(page);
			});
		},
		onRowClick(grid, page) {
			this.openPage(page.Id);
		},
		openHistory(pageId) {
			this.$refs.historyPopup.show('content_page', pageId);
		},
		onRestored() {
			this.$refs.pagePopup.close();
			this.loadData();
		},
		onDelete(page) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeletePage, page).then(function () {
				arr.Remove(loc.pages, page);
			});
		}
	}
};
</script>
