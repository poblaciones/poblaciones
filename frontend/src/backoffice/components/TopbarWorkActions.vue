<template>
	<div class="cartographyActions">
		<mp-row-menu v-if="isNarrow" :items="menuItems" label="Opciones de la cartografía" class="actionIcon" />
		<template v-else>
			<md-button v-if="Work.CanEdit()" class="md-icon-button actionIcon" @click="openCustomize">
				<md-icon>tune</md-icon>
				<md-tooltip md-direction="bottom">Personalizar</md-tooltip>
			</md-button>
			<md-button class="md-icon-button actionIcon" @click="openMetadata">
				<md-icon>label</md-icon>
				<md-tooltip md-direction="bottom">Metadatos</md-tooltip>
			</md-button>
			<md-button class="md-icon-button actionIcon" @click="openStats">
				<md-icon>bar_chart</md-icon>
				<md-tooltip md-direction="bottom">Estadísticas</md-tooltip>
			</md-button>
			<md-button v-if="Work.CanAdmin()" class="md-icon-button actionIcon" @click="openShare">
				<md-icon>person_add</md-icon>
				<md-tooltip md-direction="bottom">Compartir</md-tooltip>
			</md-button>
		</template>
		<share-popup ref="sharePopup"></share-popup>
		<statistics-popup ref="statisticsPopup"></statistics-popup>
		<customize-popup ref="customizePopup"></customize-popup>
	</div>
</template>

<script>
import SharePopup from '@/backoffice/views/Permissions/SharePopup.vue';
import StatisticsPopup from '@/backoffice/views/Statistics/StatisticsPopup.vue';
import CustomizePopup from '@/backoffice/views/Customize/CustomizePopup.vue';
import narrowScreen from '@/common/mixins/narrowScreen';

export default {
	name: 'TopbarWorkActions',
	mixins: [narrowScreen],
	components: {
		SharePopup,
		StatisticsPopup,
		CustomizePopup
	},
	computed: {
		Work() { return window.Context.CurrentWork; },
		menuItems() {
			const items = [];
			if (this.Work.CanEdit()) {
				items.push({ caption: 'Personalizar', onClick: this.openCustomize });
			}
			items.push({ caption: 'Metadatos', onClick: this.openMetadata });
			items.push({ caption: 'Estadísticas', onClick: this.openStats });
			if (this.Work.CanAdmin()) {
				items.push({ caption: 'Compartir', onClick: this.openShare });
			}
			// En escritorio esta vista se abre desde la barra lateral.
			if (this.Work.IsPublicData()) {
				items.push({ caption: 'Bienvenida', onClick: this.openOnboarding });
			}
			return items;
		}
	},
	methods: {
		openCustomize() { this.$refs.customizePopup.show(); },
		openStats() { this.$refs.statisticsPopup.show(); },
		openShare() { this.$refs.sharePopup.show(); },
		openMetadata() {
			this.openSection('/metadata');
		},
		openOnboarding() {
			this.openSection('/onboarding');
		},
		openSection(section) {
			var path = '/cartographies/' + window.Context.CurrentWork.properties.Id + section;
			// La ruta redirige a su primera pestaña: navegar estando ya en la sección es una navegación redundante
			if (this.$route.path.indexOf(path) === 0) {
				return;
			}
			this.$router.push({ path: path });
		},
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
.cartographyActions {
	display: flex;
	align-items: center;
	margin-right: 0px;
}
.actionIcon { margin: 0 2px; }
.actionIcon .md-icon { color: var(--topbar-icon) !important; }
</style>
