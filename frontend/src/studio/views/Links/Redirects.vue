<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>
		<redirect-popup ref="redirectPopup" @completed="loadData"></redirect-popup>

		<div class="md-layout-item md-size-100">
			<md-button @click="createNew">
				<md-icon>add_circle_outline</md-icon>
				Nueva redirección
			</md-button>
		</div>

		<div class="md-layout-item md-size-100">
			<mp-grid :items="redirects"
							 :columns="columns"
							 :rowClick="onRowClick"
							 canDelete
							 entityName="redirección"
							 emptyMessage="No hay redirecciones."
							 @itemDelete="onDelete" />
		</div>
	</div>
</template>

<script>
import arr from '@/common/framework/arr';
import RedirectPopup from './RedirectPopup';

export default {
	name: 'Redirects',
	components: {
		RedirectPopup
	},
	data() {
		return { redirects: [] };
	},
	computed: {
		columns() {
			return [
				{ property: 'Source', caption: 'Dirección anterior' },
				{ property: 'Target', caption: 'Destino' }
			];
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo redirecciones', window.Db, window.Db.GetRedirects).then(function (redirects) {
				loc.redirects = redirects;
			});
		},
		createNew() {
			this.$refs.redirectPopup.show({ Id: null, Source: '', Target: '' });
		},
		onRowClick(grid, redirect) {
			this.$refs.redirectPopup.show(redirect);
		},
		onDelete(redirect) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeleteRedirect, redirect).then(function () {
				arr.Remove(loc.redirects, redirect);
			});
		}
	}
};
</script>
