<template>
	<div id="topBarContainer">
		<div id="topBar" class="topbar topbarFlex">
			<a v-if="isNarrow" class="backToList" :href="'/users#' + getBackRoute" aria-label="Volver a las cartografías">
				<md-icon>arrow_back</md-icon>
			</a>
			<topbar-logo v-else class="home-logo" style="margin-top: -4px" />
			<readonly-warning />

			<div v-if="isNarrow" class="narrowTitle">{{ Work.properties.Metadata.Title }}</div>
			<div v-else class="titleBox">
				<div>
					<div v-if="Work.properties.IsExample" style=" float: left; font-size: 24px; padding-top: 5px; padding-right: 10px; padding-left: 10px;">
						Ejemplos >
					</div>
					<div class="md-layout md-gutter" style="margin-top: -21px; max-width: 100%">
						<div class="md-layout-item md-size-100">
							<mp-text id="workTitle" :canEdit="Work.CanEdit()" label="" :alignRight="true" :largeFont="true"
											 :maxlength="150" class="fieldTitle" :lighterColor="true"
											 :required="true" @update="UpdateTitle"
											 v-model="Work.properties.Metadata.Title" />
						</div>
					</div>
				</div>
			</div>
			<div class="topRight">
				<!--backoffice-links><backoffice-links-->
				<topbar-work-actions></topbar-work-actions>
				<home-menu></home-menu>
				<profile-menu></profile-menu>
			</div>
		</div>
		<invoker ref="invoker"></invoker>
		<stepper ref="TestStepper" title="Asistente de prueba">
		</stepper>
	</div>
</template>

<script>
import { mapGetters } from 'vuex';
import Context from '@/backoffice/classes/Context';
import TopbarWorkActions from '@/backoffice/components/TopbarWorkActions.vue';
import ProfileMenu from '@/common/widgets/Account/ProfileMenu.vue';
import HomeMenu from '@/common/widgets/HomeMenu.vue';
import TopbarLogo from '@/common/widgets/TopbarLogo';
import ReadonlyWarning from '@/common/widgets/ReadonlyWarning';
import narrowScreen from '@/common/mixins/narrowScreen';

export default {
	name: 'topBar',
	mixins: [narrowScreen],
	components: {
		TopbarLogo,
		TopbarWorkActions,
		ReadonlyWarning,
		ProfileMenu,
		HomeMenu
	},
	computed: {
		Work() { return window.Context.CurrentWork; },
		getBackRoute() {
			if (this.Work.properties.Type == 'P') {
				return '/public';
			} else 	if (this.Work.properties.Type == 'R') {
				return '/';
			} else {
				throw new Error('Tipo de obra no reconocida para getBackRoute.');
			}
		}
	},
	mounted() {
		window.addEventListener('resize', this.handleResize);
		this.handleResize();
	},
	beforeDestroy() {
		window.removeEventListener('resize', this.handleResize);
	},
	data() {
		return {
			};
	},
	methods: {
		handleResize() {
			var parentwidth = document.getElementById('topBarContainer').offsetWidth;
			document.getElementById('topBar').style.width = parentwidth + 'px';
		},
		UpdateTitle() {
			var loc = this;
			this.$refs.invoker.doSave(this.Work.Metadata,
				this.Work.Metadata.UpdateMetadata).then(function () {
					window.Db.RenameWork(loc.Work.properties.Id, loc.Work.properties.Metadata.Title);
				});
			return true;
		},
		beginTest() {
			this.$refs.TestStepper.startUrl = this.Work.GetStartWorkTestUrl();
			this.$refs.TestStepper.stepUrl = this.Work.GetStepWorkTestUrl();
			this.$refs.TestStepper.Start();
		},
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
.backIcon {
	font-size: 28px;
	color: var(--topbar-icon);
}

.fieldTitle {
	-webkit-text-fill-color: var(--mp-text)!important;
	font-size: 24px!important;
}

.fieldTitle .md-input {
	-webkit-text-fill-color: var(--mp-text)!important;
}

.titleLine {
	margin-left: 38px;
	/* Reserva espacio para la zona derecha:
	   BackofficeLinks (~280px) + TopbarWorkActions (~130px) + ProfileMenu (~55px) + margen (~15px) */
	margin-right: 490px;
	color: var(--mp-text);
	white-space: nowrap;
	text-overflow: ellipsis;
	font-size: 24px;
	line-height: 1.2em;
}

#topBar {
	display: flex;
	align-items: flex-start;
}

.backLink {
	margin-left: auto;
	flex: none;
}

.titleBox {
	flex: 0 1 calc(max(600px, 30%));
}

	.topRight {
		flex: 0 0 auto;
		padding-left: 6px;
		margin-top: -15px;
		display: flex;
		flex-direction: row;
		align-items: center;
		height: 55px;
	}

.backToList {
	display: flex;
	flex: none;
	align-items: center;
	justify-content: center;
	width: 40px;
	height: 40px;
}

.narrowTitle {
	flex: 1 1 auto;
	min-width: 0;
	overflow: hidden;
	font-size: 17px;
	line-height: 40px;
	text-overflow: ellipsis;
	white-space: nowrap;
}

@media (max-width: 768px) {
	.topRight {
		height: 40px;
		margin-top: 0;
		padding-left: 0;
	}
}

#topBarContainer {
	position: fixed;
  top: 0px;
  left: 0px;
  width: 100%;
  z-index: 1002;
}
</style>
