<template>
	<mp-row-menu v-if="isNarrow" icon="apps" label="Otros sitios de administración" :items="menuItems" />
	<div v-else class="adminButton">
		<md-button @click="goAdmin" class="md-raised" :class="{ 'md-primary': isCurrent('admin') }"
							 :aria-current="ariaCurrent('admin')">
			Administración
		</md-button>
		<md-button @click="goPacks" class="md-raised" :class="{ 'md-primary': isCurrent('packs') }"
							 :aria-current="ariaCurrent('packs')">
			Paquetes
		</md-button>
		<md-button @click="goStudio" class="md-raised" v-if="showStudio" :class="{ 'md-primary': isCurrent('studio') }"
							 :aria-current="ariaCurrent('studio')">
			Contenidos
		</md-button>
		<md-button @click="goLogs" class="md-raised" v-if="isAdmin">
			Logs
		</md-button>
	</div>
</template>

<script>
import narrowScreen from '@/common/mixins/narrowScreen';

export default {
	name: 'adminLinks',
	mixins: [narrowScreen],
	components: {
	},
	props: {
		// Sitio en el que se muestran los botones ('admin', 'packs' o 'studio'); su botón queda marcado como seleccionado.
		current: { type: String, default: '' }
	},
	data() {
		return {	};
	},
	computed: {
		isAdmin() {
			return window.Context.IsAdmin();
		},
		showStudio() {
			const configuration = window.Context.Configuration;
			return this.isAdmin && Boolean(configuration && configuration.ContentEnabled);
		},
		menuItems() {
			const items = [
				{ caption: 'Administración', onClick: this.goAdmin },
				{ caption: 'Paquetes', onClick: this.goPacks }
			];
			if (this.showStudio) {
				items.push({ caption: 'Contenidos', onClick: this.goStudio });
			}
			if (this.isAdmin) {
				items.push({ caption: 'Logs', onClick: this.goLogs });
			}
			return items;
		}
	},
	methods: {
		isCurrent(site) {
			return this.current === site;
		},
		ariaCurrent(site) {
			if (this.isCurrent(site)) {
				return 'page';
			}
			return null;
		},
		goAdmin() {
				var url = '/admins';
				window.open(url, '_blank');
		},
		goPacks() {
			var url = '/packs';
			window.open(url, '_blank');
		},
		goStudio() {
			window.open('/studio', '_blank');
		},
		goLogs() {
				var url = window.host + '/logs';
				window.open(url, '_blank');
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.adminButton {
		float: right;
		font-size: 12px;
		padding-top: 15px;
		margin-top: -12px;
	}
</style>

