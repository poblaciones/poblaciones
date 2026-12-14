<template>
	<div class="metricPanel">
		<div class="dragHandle exp-hiddable-block" v-if="!metric.IsLocked">
			<div style="top: -10px; position: absolute; left: 0; right: 0">
				<drag-horizontal title="Arrastrar para reubicar" />
			</div>
		</div>
		<template v-if="!Embedded.Readonly">
			<MetricTopButtons v-if="!Embedded.Readonly" :metric="metric" :clipping="clipping" :key="metric.index"
											class="exp-hiddable-block" @RankingShown="rankingShown" :valueCompare="compare" :useCompare="allowCompare" @clickCompare="toggleCompare" />
		</template>
		<div v-if="isSimpleMetric && metric.SelectedVersion().Levels.length < 2">
			<h4 class="title" @click="clickLabel(singleLabel)" style="margin-bottom: 6px; cursor: pointer;">
				<i v-if="singleLabel.Visible" :style="'border-color: ' + singleLabel.FillColor + '; color: ' + singleLabel.FillColor + dropBorder(singleLabel.FillColor)"
					 class="fa drop fa-tint exp-category-bullets-large smallIcon"></i>
				<i v-else class="fa drop fa-tint exp-category-bullets-large smallIcon action-muted"  style="border-color: inherit" />
				{{ metric.properties.Metric.Name }} <span style="font-size: .95em" :class="getMuted()">
					({{ (singleLabel.Values.Count === '' ? '0' : h.formatNum(singleLabel.Values.Count)) }})
				</span>
			</h4>
			<mp-partition-badge :metric="metric" style="padding-bottom: 7px;" />

			<mp-filter-badge style="margin-top: 0.3rem; margin-bottom: 0.9rem;" v-if="hasUrbanityFilter && urbanity != 'N'"
											 :title="getUrbanityTextActive" :tooltip="getUrbanityTextTooltip"
											 @click="changeUrbanity('N')" />
			<mp-collapse>
				<div ref="rankings" v-if="rankingVisible" class="rankingBox">
					<Ranking :metric="metric" :clipping="clipping" />
				</div>
			</mp-collapse>
		</div>
		<template v-else>
			<h4 class="title">
				{{ metric.properties.Metric.Name }}
			</h4>
			<div class="filterRow">
				<mp-partition-badge :metric="metric" />
				<variableSelector :metric="metric" :members="groupMembers" @variableChanged="variableChanged" />
			</div>

			<mp-filter-badge style="margin-top: 0.9rem;" v-if="hasUrbanityFilter && urbanity != 'N'"
											 :title="getUrbanityTextActive" :tooltip="getUrbanityTextTooltip"
											 @click="changeUrbanity('N')" />
			<MetricVariables v-if="metric.HasSeparateBottomLevel()" @variableChanged="variableChanged"
											 :metric="metric" :fixedLevel="metric.BottomLevel()" :style="bottomBlockStyle">
				<mp-collapse>
					<div ref="rankings" v-if="rankingVisible" class="rankingBox">
						<Ranking :metric="metric" :clipping="clipping" />
					</div>
				</mp-collapse>
			</MetricVariables>
			<MetricVariables :metric="metric" :members="groupMembers" :clipping="clipping" @variableChanged="variableChanged">
				<mp-collapse>
					<div ref="rankings" v-if="rankingVisible" class="rankingBox">
						<Ranking :metric="metric" :clipping="clipping" />
					</div>
				</mp-collapse>
			</MetricVariables>
		</template>
		<div class="coverageBox" v-if="hasLegends(metric.SelectedLevel())">
			<template v-for="variable, index in metric.SelectedLevel().Variables">
				<div v-if="(index === metric.SelectedLevel().SelectedVariableIndex || metric.SelectedLevel().Variables.length == 1) && variable.Legend !== null && variable.Legend !== ''" :key="index">
					<span style="padding-right: 2px;">{{ variable.Asterisk }}</span>{{ variable.Legend }}
				</div>
			</template>
		</div>
		<div class="sourceRow">
			<div class="mp-btn-group" v-if="!useComparer || !metric.Compare.Active" style="float: left">
				<button v-for="(ver, index) in metric.properties.Versions" :key="ver.Id" type="button"
								@click="changeSelectedVersionIndex(index)"
								class="mp-btn exp-serie-item"
								:class="getActive(index)"
								:aria-pressed="$ariaPressed(isVersionSelected(index))">
					{{ ver.Version.Name }}
				</button>
			</div>
			<div class="mp-btn-group" v-if="useComparer && metric.Compare.Active" style="float: left">
				<button v-for="pair in metric.Compare.GetVersionsWithComparableVariables()" :key="pair.version.Id" type="button"
								@click="changeSelectedVersionIndexCompare(pair.index)"
								class="mp-btn exp-serie-item"
								:class="getActiveCompare(pair.version)"
								:aria-pressed="$ariaPressed(isCompareVersionSelected(pair.version))">
					{{ pair.version.Version.Name }}
				</button>
			</div>
			<Source :sourceTitle="metric.properties.Metric.Name" v-if="!Embedded.Readonly && !$isMobile()" :useCompare="allowCompare"
														:valueCompare="compare" :compareTitle="compareContent" :useRanking="metric.useRankings()" :valueRanking="metric.ShowRanking"
														:useTable="Use.UsePivot"
							@clickRanking="rankingShown" @clickDownload="clickDescargar" @clickSource="clickFuente" @clickCompare="toggleCompare"
							@clickTable="openTable" />
			<div style="clear: both; height: 0px"></div>
		</div>
		</div>
</template>
<script>

import MetricVariables from './metricVariables';
import VariableSelector from './variableSelector';
import MetricGroups from '@/map/classes/MetricGroups';
//https://github.com/drewjbartlett/vue-switches
import MetricTopButtons from './metricTopButtons';
	import Source from './source';
	import arr from '@/common/framework/arr';
	import color from '@/common/framework/color';

	import Ranking from './ranking';
import MpCollapse, { DURACION_COLAPSO_MS } from '@/map/components/controls/mpCollapse';
import DragHorizontal from 'vue-material-design-icons/DragHorizontal.vue';
import Helper from '@/map/js/helper';
import 'vue-slider-component/theme/default.css';
// slider doc: https://nightcatsama.github.io/vue-slider-component/#/api/methods

export default {
	name: 'metric',
	components: {
		MetricTopButtons,
		Source,
		DragHorizontal,
		MetricVariables,
		VariableSelector,
		Ranking,
		MpCollapse
	},
	props: [
		'metric',
		'clipping',
		// Capas de las otras variables del indicador mostradas con una trama múltiple (ver MetricGroups).
		'members',
		],
	data() {
		return {
			compareVersions: [null, null],
			lastVersionClicked: -1,
			compare: false
		};
	},
		mounted() {
			if (this.metric.Compare.Active) {
				this.compare = true;
			}
	},
		methods: {
			dropBorder(dropColor) {
				if (color.IsReallyLightColor(dropColor)) {
					var strokeColor = color.ReduceColor(dropColor, .5);
					return '; text-shadow: 0 0 1px ' + strokeColor + '; font-size: 13px';
				}
				else {
					return '';
				}
			},
			isCompareVersionSelected(version) {
				return this.compareVersions[0] === version.Version.Name || this.compareVersions[1] === version.Version.Name;
			},
			getActiveCompare(version) {
				var minIndex = this.compareVersions[0];
				var maxIndex = this.compareVersions[1];
				if (this.metric.properties.Versions.length == 1) {
					return ' frozen';
				} else if (minIndex === version.Version.Name || maxIndex === version.Version.Name) {
					return ' is-selected';
				}
				return '';
			},
		isVersionSelected(index) {
			return this.metric.properties.SelectedVersionIndex === index;
		},
		getActive(index) {
			if (this.metric.properties.Versions.length == 1) {
				return ' frozen';
			} else if (this.metric.properties.SelectedVersionIndex === index) {
				return ' is-selected';
			}
			return '';
			},
		getMuted() {
			if (this.metric.IsUpdatingSummary) {
				return ' mp-dimmed';
			} else {
				return '';
			}
		},
		clickLabel(label) {
			label.Visible = !label.Visible;
			this.metric.RefreshMap();
		},
		// Muestra como tabla solo este indicador, con la selección del mapa: una vez por cada variable mostrada.
		openTable() {
			window.Popups.TableView.show([this.metric].concat(this.groupMembers));
		},
		clickDescargar() {
			window.Popups.MetricDownload.show(this.metric);
		},
		clickFuente() {
			window.Popups.WorkMetadata.showByMetric(this.metric, this.metric.properties.Metric.Name);
		},
		hasCompareMetadata() {
			// Ubicaciones y zonas se vinculan por código: no hay equivalencias geográficas que documentar
			if (this.metric.SelectedLevel().Dataset.Type !== 'D') {
				return false;
			}
				return this.metric.SelectedLevel().GeographyId !== this.metric.Compare.SelectedLevel().GeographyId;
		},
		clickCompareFuente() {
			var geographyId = this.metric.SelectedLevel().GeographyId;
			var compareGeographyId = this.metric.Compare.SelectedLevel().GeographyId;
			var meta = this.metric.properties.ComparableMetadata;
			for (var item of meta.TupleGeography) {
				if (item.GeographyId === geographyId && item.CompareGeographyId === compareGeographyId) {
					var item = arr.GetById(meta.Metadata, item.MetadataId);
					window.Popups.CompareMetadata.show(item, this.metric.properties.Metric.Name);
					return;
				}
			}
			alert("No se ha encontrado metadatos para esta comparación.");
		},
		toggleCompare() {
			var loc = this;
			if (!this.metric.Compare.Active) {
				loc.metric.Compare.Active = true;
				this.compare = true;
				loc.updateCompareVersions();
				loc.metric.SelectComparisonMetric();
			} else {
				loc.metric.Compare.Active = false;
				this.compare = false;
			}
			loc.metric.CheckValidMetric();
			loc.metric.UpdateSummary();
			loc.metric.UpdateMap();

		},
		hasLegends(level) {
			for (var variable of level.Variables) {
				if (variable.Legend !== null && variable.Legend.length > 0) {
					return true;
				}
			}
			return false;
		},
		sliderChanged(value) {
			var minIndex = this.versionsArray.indexOf(value[0]);
			var maxIndex = this.versionsArray.indexOf(value[1]);

			if (minIndex != this.metric.Compare.SelectedVersionIndex) {
				this.metric.Compare.SelectVersion(minIndex);
			}
			if (maxIndex != this.metric.SelectedVersionIndex) {
				this.metric.SelectVersion(maxIndex);
			}
		},
			changeSelectedVersionIndexCompare(index) {
				// tiene que decidir si deselecciona el derecho o el izquierdo
				var minIndex = this.versionsArray.indexOf(this.compareVersions[0]);
				var maxIndex = this.versionsArray.indexOf(this.compareVersions[1]);
				if (index === minIndex || index === maxIndex) {
					this.lastVersionClicked = index;
					return;
				}
				// si es inferior al inferior, es compare
				if (index < minIndex) {
					this.metric.Compare.SelectVersion(index);
					this.updateCompareVersions();
					return;
				}
				// si es superior al mayor, es version
				if (index > maxIndex) {
					this.metric.SelectVersion(index);
					this.updateCompareVersions();
					return;
				}
				//
				if (this.lastVersionClicked !== -1) {
					if (this.lastVersionClicked == maxIndex) {
						this.metric.SelectVersion(index);
					} else {
						this.metric.Compare.SelectVersion(index);
					}
					this.lastVersionClicked = index;
					this.updateCompareVersions();
					return;
				}
				this.metric.Compare.SelectVersion(index);
				this.updateCompareVersions();
				this.lastVersionClicked = index;
			},
		changeSelectedVersionIndex(index) {
			this.metric.SelectVersion(index);
		},
		changeUrbanity(mode) {
			this.metric.properties.SelectedUrbanity = mode;
			window.SegMap.SaveRoute.UpdateRoute();
			window.SegMap.UpdateMap();
		},
		changeMetricVisibility() {
			this.metric.ChangeMetricVisibility();
			},
			variableChanged() {
				if (this.metric.Compare.Active && !this.metric.hasComparableVariables()) {
					this.toggleCompare();
				}
				this.updateCompareVersions();
			},
			updateCompareVersions() {
				if (!this.metric.Compare.Active || !this.metric.SelectedVariable()) {
					return;
				}
				if (this.metric.Compare.SelectedVersion() &&
					this.metric.Compare.SelectedVersionIndex > this.metric.properties.SelectedVersionIndex) {
					this.metric.Compare.SelectedVersionIndex = this.metric.properties.SelectedVersionIndex;
				}
				if (this.metric.Compare.SelectedVersion() &&
					this.metric.Compare.SelectedVersionIndex == 0 && this.metric.properties.SelectedVersionIndex == 0) {
					this.metric.properties.SelectedVersionIndex = 1;
				}

				var versionsArray = this.metric.Compare.GetVersionsWithComparableVariables();
				var versionCompare = this.metric.Compare.SelectedVersion();

				if (versionCompare) {
					// avanza si ambas están en lo comparable
					if (this.versionsAreOk(versionsArray)) {
						this.compareVersions = [versionCompare.Version.Name, this.metric.SelectedVersion().Version.Name];
						window.SegMap.SaveRoute.UpdateRoute();
						return;
					}
					// Trata de moverlo...
					// Se fija si lo puede atrasar
					var selectedVersion = this.metric.SelectedVersion();
					if (versionCompare.Version === selectedVersion) {
						for (var i = 1; i < versionsArray.length; i++) {
							if (versionsArray[i] === versionCompare.Version.Name) {
								this.metric.Compare.SelectVersion(i - 1);
								versionCompare = this.metric.Compare.SelectedVersion();
								break;
							}
						}
					}
					// Se fija si lo puede adelantar
					if (versionCompare.Version === selectedVersion.Version) {
						for (var i = this.metric.SelectedVersionIdex + 1; i < versionsArray.length; i++) {
							if (versionsArray[i] !== selectedVersion.Version.Name) {
								this.metric.SelectVersion(i);
								selectedVersion = this.metric.SelectedVersion();
								break;
							}
						}
					}
					if (this.versionsAreOk(versionsArray)) {
						this.compareVersions = [versionCompare.Version.Name, this.metric.SelectedVersion().Version.Name];
						window.SegMap.SaveRoute.UpdateRoute();
						return;
					}
				}

				// No tiene nada indicado... pone algo
				var v1, v2;
				if (versionsArray.length == 1) {
					v1 = versionsArray[0];
					v2 = versionsArray[0];
				} else {
					v1 = versionsArray[versionsArray.length - 2];
					v2 = versionsArray[versionsArray.length - 1];
				}
				// Las actualiza
				if (this.metric.Compare.SelectedVersionIdex !== v1.index) {
					this.metric.Compare.SelectVersion(v1.index);
				}
				if (this.metric.properties.SelectedVersionIdex !== v2.index) {
					this.metric.SelectVersion(v2.index);
				}
				this.compareVersions = [v1.version.Version.Name, v2.version.Version.Name];
				window.SegMap.SaveRoute.UpdateRoute();
		},
			versionsAreOk(versionsArray) {
				var versionCompare = this.metric.Compare.SelectedVersion();
				if (versionCompare) {
					// avanza si ambas están en lo comparable
					var selectedVersion = this.metric.SelectedVersion();
					if (versionCompare.Version.Name != selectedVersion.Version.Name &&
						this.inVersionsArray(versionsArray, versionCompare.Version)
						&& this.inVersionsArray(versionsArray, selectedVersion.Version) &&
						this.metric.properties.SelectedVersionIndex > this.metric.Compare.SelectedVersionIndex) {
						return true;
					}
				}
				return false;
			},
			rankingShown() {
				this.metric.ShowRanking = !this.metric.ShowRanking;
				window.SegMap.SaveRoute.UpdateRoute();
				if (this.metric.ShowRanking) {
					var vScrollTo = require('vue-scrollto');
					var loc = this;
					// Se espera a que termine la animación de apertura: el desplazamiento se calcula con el alto final del ranking.
					setTimeout(function () {
						vScrollTo.scrollTo(loc.$refs.rankings, 500, { container: '#panRight', force: false });
					}, DURACION_COLAPSO_MS + 100);
				}
		},
		inVersionsArray(versionsArray, version) {
				for (var arrVersion of versionsArray) {
					if (arrVersion.version.Version.Name == version.Name) {
						return true;
					}
				}
				return false;
		},
		remove(e) {
			e.preventDefault();
			this.metric.Remove();
		}
	},
	computed: {
		groupMembers() {
			if (this.members) {
				return this.members;
			}
			return [];
		},
		groupSignature() {
			return MetricGroups.SharedSignature(this.metric);
		},
		rankingVisible() {
			return this.metric.ShowRanking && this.metric.useRankings();
		},
		// Con el detalle de las ubicaciones desplegado, el bloque de niveles agregados debe quedar separado:
		// pegado a la tabla se lee como la unidad de sus valores. Con el detalle cerrado, las filas se apilan juntas.
		bottomBlockStyle() {
			var level = this.metric.BottomLevel();
			var detailVisible = !this.metric.SelectedVersion().LabelsCollapsed &&
				this.metric.SelectedLevel() === level &&
				level.SelectedVariableIndex >= 0;
			if (detailVisible) {
				return '';
			}
			return 'margin-bottom: -1.5rem;';
		},
			Use() {
				return window.Use;
		},
		allowCompare() {
			return !this.Embedded.Readonly && this.useComparer && this.hasComparableVariables;
		},
		hasComparableVariables() {
			return this.metric.canCompareSelectedVariable();
		},
			Embedded() {
				return window.Embedded;
		},
		compareContent() {
			if (!this.metric.SelectedVariable()) {
				return '';
			} else if (this.compareVersions[0] == null || this.compareVersions[1] == null) {
				return "";
			} else {
				return "Comparación " + this.compareVersions[0] + "-" + this.compareVersions[1];
			}
		},
		useComparer() {
			return window.Use.UseCompareSeries && this.metric.properties.Comparable && this.metric.properties.Versions.length > 1;
		},
			urbanity() {
				return this.metric.properties.SelectedUrbanity;
			},
			h() {
				return Helper;
			},
			hasUrbanityFilter() {
				return this.Use.UseUrbanity && this.metric.SelectedLevel().HasUrbanity;
		},
		versionsArray() {
			var ret = [];
			for (var version of this.metric.properties.Versions) {
				ret.push(version.Version.Name);
			}
			return ret;
		},
		getUrbanityTextTooltip() {
				return this.metric.GetSelectedUrbanityInfo().tooltip;
			},
			getUrbanityTextActive() {
				return this.metric.GetSelectedUrbanityInfo().label;
			},
			isSimpleMetric() {
				return (this.metric.SelectedLevel().Variables.length === 1 &&
					this.metric.SelectedLevel().Variables[0].IsSimpleCount && this.metric.SelectedLevel().Variables[0].ValueLabels.length === 1);
			},
			singleLabel() {
				var variable = this.metric.SelectedLevel().Variables[0];
				return variable.ValueLabels[0];
			}
		},
		watch: {
			// Lo que cambie en el indicador (serie, nivel, trama, opciones, filtros) se lleva a las otras variables
			// mostradas, venga del panel, de la personalización o de la ruta.
			groupSignature() {
				if (this.groupMembers.length > 0) {
					window.SegMap.Metrics.SyncGroup(this.metric);
				}
			},
			'metric'() {
				this.compare = this.metric.Compare.Active;
			},
			'compare'() {
				this.metric.Compare.Active = this.compare;
				this.metric.CheckValidMetric();
				//this.toggleCompare();
				if (this.metric.Compare.Active) {
					this.updateCompareVersions();
				}
				this.metric.UpdateSummary();
				this.metric.UpdateMap();
			}
		}
};
</script>
<style>
.vue-slider-process {
	background-color: #666 !important;
}
	.vue-slider-mark-label {
		font-size: 12px !important;
		border-radius: 26px;
		border-style: solid;
		padding: 2px 5px;
		border-radius: 20px;
		box-sizing: border-box;
		border-width: 2px;
		background-color: transparent;
		font-weight: 500;
		border-color: #66615B;
		color: #66615B;
	}

	.vue-slider-mark-label-active {
		color: #333;
		background-color: #d4d4d4;
	}
	.vue-slider-dot-handle-focus {
		box-shadow: 0px 0px 1px 2px rgba(90, 90, 90, 0.36) !important;
	}
	.vue-switcher-theme--bootstrap.vue-switcher-color--default div:after {
		background-color: #888;
	}

	.vue-switcher-theme--bootstrap.vue-switcher-color--default div {
		background-color: #d7d7d7;
	}

	.vue-switcher-theme--bootstrap.vue-switcher-color--default.vue-switcher--unchecked div:after {
		background-color: #b3b3b3;
	}

	.vue-switcher-theme--bootstrap.vue-switcher-color--default.vue-switcher--unchecked div {
		background-color: #ebebeb;
	}

</style>
<style scoped >
	.filterRow {
		display: flex;
		flex-wrap: wrap;
		column-gap: 8px;
	}

	.metricBlock {
		padding-top: 1px;
		cursor: default;
	}

	.rankingBox {
		padding: 16px 0px 0px 0px;
	}
	.smallIcon {
		font-size: 14px;
		margin-top: 2px
	}

	.compareLabel {
		margin-top: 4px;
		margin-left: 4px;
		float: left;
	}
</style>
