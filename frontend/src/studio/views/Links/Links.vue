<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>
		<link-popup ref="linkPopup" :blocks="blocks" @completed="loadData"></link-popup>
		<history-popup ref="historyPopup" @completed="loadData"></history-popup>

		<div class="md-layout-item md-size-100 filters">
			<div class="blockFilter">
				<mp-select label="Bloque" :list="blocks" :modelKey="true" v-model="block"></mp-select>
			</div>
			<md-button @click="createNew">
				<md-icon>add_circle_outline</md-icon>
				Nuevo enlace
			</md-button>
		</div>

		<div class="md-layout-item md-size-100">
			<mp-grid :items="blockLinks"
							 :columns="linkColumns"
							 :actions="linkActions"
							 :rowClick="onLinkClick"
							 :pageSize="null"
							 canDelete
							 entityName="enlace"
							 emptyMessage="No hay enlaces en este bloque."
							 @itemDelete="onLinkDelete" />
		</div>
	</div>
</template>

<script>
import arr from '@/common/framework/arr';
import LinkPopup from './LinkPopup';
import HistoryPopup from '../../components/HistoryPopup';

export default {
	name: 'Links',
	components: {
		LinkPopup,
		HistoryPopup
	},
	data() {
		return {
			block: 'footer_site',
			links: [],
			// Deben coincidir con StudioLinkService::BLOCKS.
			blocks: [
				{ Id: 'footer_site', Caption: 'Pie: el sitio' },
				{ Id: 'footer_data', Caption: 'Pie: los datos' },
				{ Id: 'footer_social', Caption: 'Redes' },
				{ Id: 'footer_logo', Caption: 'Pie: logos' },
				{ Id: 'header_logo', Caption: 'Encabezado: logo' },
				{ Id: 'needs', Caption: '¿Qué necesita preparar?' },
				{ Id: 'home_row', Caption: 'Filas del inicio' }
			]
		};
	},
	computed: {
		blockLinks() {
			return this.links.filter((link) => link.Block === this.block);
		},
		linkColumns() {
			return [
				{ property: 'Caption', caption: 'Texto', sortable: false },
				{ property: 'Url', caption: 'Destino', sortable: false }
			];
		},
		linkActions() {
			var loc = this;
			return [
				{ icon: 'arrow_upward', caption: 'Subir', onClick: function (grid, link) { loc.move(link, -1); } },
				{ icon: 'arrow_downward', caption: 'Bajar', onClick: function (grid, link) { loc.move(link, 1); } },
				{ icon: 'history', caption: 'Cambios anteriores', onClick: function (grid, link) { loc.$refs.historyPopup.show('content_link', link.Id); } }
			];
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo enlaces', window.Db, window.Db.GetLinks).then(function (links) {
				loc.links = links;
			});
		},
		createNew() {
			this.$refs.linkPopup.show({
				Id: null, Block: this.block, Caption: '', Url: '', Icon: '', TopicId: null, VideoId: null, Summary: '', Order: null
			});
		},
		onLinkClick(grid, link) {
			this.$refs.linkPopup.show(link);
		},
		move(link, offset) {
			var loc = this;
			const ids = this.blockLinks.map(function (item) { return item.Id; });
			const position = ids.indexOf(link.Id);
			const target = position + offset;
			if (target < 0 || target >= ids.length) {
				return;
			}
			ids.splice(position, 1);
			ids.splice(target, 0, link.Id);
			this.$refs.invoker.doSave(window.Db, window.Db.SetLinksOrder, ids).then(function () {
				loc.loadData();
			});
		},
		onLinkDelete(link) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeleteLink, link).then(function () {
				arr.Remove(loc.links, link);
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.filters {
		display: flex;
		align-items: center;
		flex-wrap: wrap;
		gap: 12px;
	}

	.blockFilter {
		width: 260px;
	}
</style>
