<template>
	<transition name="lefttrans">
		<div v-touch:swipe.left="panLeftSwipeClose">
			<div :class="(hasContent && !collapsed ? '': 'animatedFlyLeft')" class="animatedFlyAway floatLeftPanel thinScroll" :style="{ width: width + 'px' }">
				<div class="floatLeftPanelContent">
					<div v-if="isFullFront" style="display: flex; height: 100%;">
						<transition name="fade" mode='out-in'>
							<feature-list :featureInfo='Full' v-if='isFullList' :enabled="enabled" @clickClose='doClose' />
							<feature-info :featureInfo='Full' v-if='isFullInfo' :enabled="enabled" @clickClose='doClose' />
							<annotations-host v-if='isFullAnnotations' />
						</transition>
					</div>
					<div id="panTop" class="split" v-if="!isFullFront"  style="display: flex; height: 100%;">
						<transition name="fade" mode='out-in'>
							<feature-list :featureInfo='Top' v-if='isTopList' :enabled="enabled" @clickClose='doClose' />
							<feature-info :featureInfo='Top' v-if='isTopInfo' :enabled="enabled" @clickClose='doClose' />
							<annotations-host v-if='isTopAnnotations' />
						</transition>
					</div>
					<div id="panBottom" class="split" v-if="!isFullFront"  style="display: flex; height: 100%;">
						<transition name="fade" mode='out-in'>
							<feature-list :featureInfo='Bottom' v-if='isBottomList' :enabled="enabled" @clickClose='doClose' />
							<feature-info :featureInfo='Bottom' v-if='isBottomInfo' :enabled="enabled" @clickClose='doClose' />
							<annotations-host v-if='isBottomAnnotations' />
						</transition>
					</div>
				</div>
			</div>
			<collapse-button v-if='hasContent' :startLeft='width + leftMargin' tooltip="panel" class="exp-hiddable-block" :collapsed='collapsed' @click="doToggle" />
		</div>
	</transition>
</template>

<script>
import FeatureInfo from '@/map/components/widgets/features/featureInfo';
import FeatureList from '@/map/components/widgets/features/featureList';
import AnnotationsHost from '@/map/components/widgets/annotations/annotationsHost';
import PanelType from '@/map/enums/PanelType';
import CollapseButton from '@/map/components/controls/collapseButton';
import Split from 'split.js';

export default {
	name: 'leftPanel',
	components: {
		FeatureInfo,
		FeatureList,
		AnnotationsHost,
		CollapseButton,
	},
	data() {
		return {
			width: 352,
			leftMargin: -1,
			hasContent: false,
			collapsed: true,
			Top: null,
			Bottom: null,
			Full: null,
			enabled: true,
			isFullFront: true,
			onlyFull: false,
			split: null,
			topHeight: 50,
		};
	},
	// created () { },
	mounted() {
		this.initSplit();
		window.addEventListener('resize', this.onResize);
	},
	beforeDestroy () {
		window.removeEventListener('resize', this.onResize);
	},
	computed: {
		isFullList() {
			return this.Full !== null
				&& this.Full.panelType == PanelType.ListPanel;
		},
		isTopList() {
			return this.Top !== null
				&& this.Top.panelType == PanelType.ListPanel;
		},
		isBottomList() {
			return this.Bottom !== null
				&& this.Bottom.panelType == PanelType.ListPanel;
		},
		isFullAnnotations() {
			return this.Full !== null
				&& this.Full.panelType == PanelType.AnnotationsPanel;
		},
		isTopAnnotations() {
			return this.Top !== null
				&& this.Top.panelType == PanelType.AnnotationsPanel;
		},
		isBottomAnnotations() {
			return this.Bottom !== null
				&& this.Bottom.panelType == PanelType.AnnotationsPanel;
		},
		isFullInfo() {
			return this.Full !== null
				&& this.Full.panelType == PanelType.InfoPanel;
		},
		isTopInfo() {
			return this.Top !== null
				&& this.Top.panelType == PanelType.InfoPanel;
		},
		isBottomInfo() {
			return this.Bottom !== null
				&& this.Bottom.panelType == PanelType.InfoPanel;
		}
	},
	methods: {
		onResize() {
			this.onlyFull = window.innerHeight < 500;
		},
		initSplit() {
			if(this.isFullFront == false
				&& this.hasSplit()) {
				const loc = this;
				this.split = Split(['#panTop', '#panBottom'], {
					direction: 'vertical',
					sizes: [this.topHeight, 100 - this.topHeight],
					minSize: 100,
					gutterSize: 6,
					onDragEnd: function(sizes) {
						loc.topHeight = sizes[0];
						window.SegMap.SaveRoute.UpdateRoute();
					},
				});
			}
		},
		arrangeSplitter() {
			if(this.isFullFront == false
				&& this.hasSplit()) {
					this.initSplit();
			} else {
				if(this.split == null) {
					return;
				}
				this.split.destroy();
			}
		},
		hasAny() {
			return this.Top !== null
				|| this.Bottom !== null
				|| this.Full !== null;
		},
		hasSplit() {
			return this.Top !== null
				&& this.Bottom !== null;
		},
		getLocated(fid) {
			if(this.Top !== null
				&& this.Top.Key.Id === fid) {
				return 'Top';
			}
			if(this.Bottom !== null
				&& this.Bottom.Key.Id === fid) {
				return 'Bottom';
			}
			if(this.Full !== null
				&& this.Full.Key.Id === fid) {
				return 'Full';
			}
			return null;
		},
		Add(featureInfo, index) {
			this.isFullFront = true;
			this.doAdd(featureInfo, 'Full', index);
		},
		AddTop(featureInfo, index) {
			this.isFullFront = false;
			this.doAdd(featureInfo, 'Top', index);
		},
		AddBottom(featureInfo, index) {
			this.isFullFront = false;
			if(this.Top !== null
				&& this.Top.Key.Id === featureInfo.Key.Id) {
				if(index !== undefined
					&& this.Top.panelType == PanelType.ListPanel) {
					this.Top.detailIndex = index;
				}
				return;
			}
			this.doAdd(featureInfo, 'Bottom', index);
		},
		Enable() {
			this.enabled = true;
		},
		Disable() {
			this.enabled = false;
		},
		doAdd(featureInfo, panelPositionEnum, index) {
			if(this.onlyFull) {
				panelPositionEnum = 'Full';
				this.isFullFront = true;
				this.Top = null;
				this.Bottom = null;
			}

			this.hasContent = true;
			this.collapsed = false;
			this[panelPositionEnum] = featureInfo;

			if(index !== undefined
				&& this[panelPositionEnum].panelType == PanelType.ListPanel) {
				this[panelPositionEnum].detailIndex = index;
			}
			window.SegMap.toolbarStates.leftPanelVisible = true;
			this.arrangePanels();
		},
		arrangePanels() {
			if(this.collapsed || this.hasAny() == false) {
				return;
			}
			if(this.Top === null
				&& this.Bottom !== null) {
				this.Top = this.Bottom;
				this.Bottom = null;
			}
			this.arrangeSplitter();
		},
		panLeftSwipeClose(direction, event) {
			if (event.srcElement.className === 'vue-slider-dot-handle' ||
				window.getSelection().toLocaleString().length > 0) {
				return;
			}
			this.doToggle();
		},
		// Cerrar el panel de una lista se puede deshacer. El de un elemento se deshace por la ruta
		// (FeatureInfoRouter), por eso no se registra acá.
		doClose(e, fid) {
			let panelPositionEnum = this.getLocated(fid);
			if(panelPositionEnum === null) {
				return;
			}
			var closed = this[panelPositionEnum];
			var layout = this.captureLayout();
			this.removePanel(panelPositionEnum);
			if (closed.panelType === PanelType.ListPanel) {
				var loc = this;
				window.SegMap.History.RecordCustom('Cerrar el panel de ' + this.listPanelName(closed),
					function () { loc.restoreLayout(layout); },
					function () { loc.removePanel(loc.getLocated(fid)); });
			}
		},
		listPanelName(panel) {
			var name = panel.Title || panel.Code;
			if (name) {
				return '«' + name + '»';
			}
			return 'la lista';
		},
		captureLayout() {
			return {
				Full: this.Full, Top: this.Top, Bottom: this.Bottom,
				isFullFront: this.isFullFront, hasContent: this.hasContent, collapsed: this.collapsed
			};
		},
		restoreLayout(layout) {
			this.Full = layout.Full;
			this.Top = layout.Top;
			this.Bottom = layout.Bottom;
			this.isFullFront = layout.isFullFront;
			this.hasContent = layout.hasContent;
			this.collapsed = layout.collapsed;
			window.SegMap.toolbarStates.leftPanelVisible = !layout.collapsed;
			this.arrangePanels();
			window.SegMap.SaveRoute.UpdateRoute();
		},
		removePanel(panelPositionEnum) {
			if (panelPositionEnum === null) {
				return;
			}
			this[panelPositionEnum] = null;

			if(this.Full === null) {
				this.isFullFront = false;
			}

			if(this.Top === null
				&& this.Bottom === null) {
				this.isFullFront = true;
			}
			if(this.hasAny() == false) {
				this.hasContent = false;
				this.collapsed = true;
			}
			this.arrangePanels();
			window.SegMap.toolbarStates.leftPanelVisible = false;
			window.SegMap.SaveRoute.UpdateRoute();
		},
		// Ocultar o mostrar el panel de información se puede deshacer, igual que el de estadísticas.
		doToggle() {
			var wasCollapsed = this.collapsed;
			var loc = this;
			this.setCollapsed(!wasCollapsed);
			var label = 'Cerrar el panel de información';
			if (wasCollapsed) {
				label = 'Abrir el panel de información';
			}
			window.SegMap.History.RecordCustom(label,
				function () { loc.setCollapsed(wasCollapsed); },
				function () { loc.setCollapsed(!wasCollapsed); });
		},
		setCollapsed(collapsed) {
			this.collapsed = collapsed;
			window.SegMap.toolbarStates.leftPanelVisible = !collapsed;
			window.SegMap.Session.UI.ToggleLeftPanel(!collapsed);
		},
		// --mp-side-offset corre hacia la derecha los paneles flotantes anclados al borde izquierdo (map/styles/layout.css).
		updateSidePanel() {
			var offset = '0px';
			if (this.collapsed) {
				window.SegMap.SetTypeControlsDefault();
			} else {
				window.SegMap.SetTypeControlsDropDown();
				if (!this.$isMobile()) {
					offset = this.width + 'px';
				}
			}
			document.documentElement.style.setProperty('--mp-side-offset', offset);
		},
		setCss(el, collapsed, onValue, offValue) {
			var values = (collapsed ? offValue : onValue);
			for (var key in values) {
				el.style[key] = values[key];
			}
		},
		updateSuroundings(cssClass, onValue, offValue) {
			let el = document.getElementsByClassName(cssClass);
			if (el.length > 0) {
				this.setCss(el[0], this.collapsed, onValue, offValue);
			} else {
				const loc = this;
				var checkExist = setInterval(function() {
					let el = document.getElementsByClassName(cssClass);
					if (el.length > 0) {
						clearInterval(checkExist);
						loc.setCss(el[0], loc.collapsed, onValue, offValue);
					}
				}, 50);
			}
		},
	},
	watch: {
		onlyFull() {
			if(this.onlyFull) {
				if(this.Full == null) {
					this.Full = this.Top;
				}
				this.isFullFront = true;
				this.Top = null;
				this.Bottom = null;
				this.arrangePanels();
			}
		},
		collapsed() {
			this.arrangePanels();
			this.updateSidePanel();
			this.updateSuroundings('edit-button',
				{ transform: 'translate(' + (this.width + this.leftMargin) + 'px)' },
				{ transform: '' }
			);
		},
	},
};
</script>

<style scoped>

.fade-enter-active, .fade-leave-active {
	transition: opacity .35s;
}
.fade-enter, .fade-leave-to {
	opacity: 0;
}


	.floatLeftPanel {
		max-height: calc(100% - 109px);
		padding-left: 12px;
		padding-top: 12px;
		position: absolute;
		z-index: 1010;
		display: flex;
		width: 340px;
	}

	.floatLeftPanelContent {
		border-radius: 12px;
		width: 100%;
		background-color: #ffffff;
		user-select: text;
		max-width: 340px;
		border: 1px solid rgba(165, 164, 164, 0.75);
		user-select: text
	}

	/* Media queries */
	@media (max-width: 768px) {
		.floatLeftPanelContent {
			border-top-right-radius: 12px;
			border-bottom-right-radius: 12px;
			border-bottom-left-radius: 0px;
			border-top-left-radius: 0px;
		border-left: 0px;
		}
		.floatLeftPanel {
			padding-left: 0px;
		}
	}
</style>

