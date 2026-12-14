<template>
	<Modal title="Personalizar indicador" ref="dialog" :showCancel="false" :showOk="false" :backgroundColor="backgroundColor">
		<div v-if="metric && metric.SelectedVariable()">
			<div class="popupSubTitle">
				Panel de información
			</div>
			<div class="fld">
				<div class="fld-label">Métrica</div>
				<div class="fld-value">
					<div class="mp-btn-group">
						<button v-for="metric in metric.getValidMetrics()" :key="metric.Key" type="button" @click="changeMetric(metric.Key)" class="mp-btn" :class="getActive(metric.Key)" :aria-pressed="$ariaPressed(isMetricSelected(metric.Key))">
							{{ metric.Caption }}
						</button>
					</div>
				</div>
			</div>
			<div class="popupSubTitle" v-if="showsLabelOptions()">
				Etiquetas
			</div>
			<div class="fld" v-if="metric.SelectedLevel().HasDescriptions">
				<div class="fld-label">Mostrar descripciones</div>
				<div class="fld-value">
					<label class="mp-radio-inline">
						<input type="radio" name="descripciones" value="1" @change="updateShowDescriptions()" v-model="metric.SelectedVariable().ShowDescriptions">Sí
					</label>
					<label class="mp-radio-inline">
						<input type="radio" name="descripciones" value="0" @change="updateShowDescriptions()" v-model="metric.SelectedVariable().ShowDescriptions">No
					</label>
				</div>
			</div>
			<div class="fld" v-if="!metric.SelectedVariable().IsSimpleCount">
				<div class="fld-label">Mostrar valores</div>
				<div class="fld-value">
					<label class="mp-radio-inline">
						<input type="radio" name="valores" value="1" @change="updateShowValues()" v-model="metric.SelectedVariable().ShowValues">Sí
					</label>
					<label class="mp-radio-inline">
						<input type="radio" name="valores" value="0" @change="updateShowValues()" v-model="metric.SelectedVariable().ShowValues">No
					</label>
				</div>
			</div>
			<div class="popupSubTitle" v-if="showsPolygonOptions()">
				Polígonos
			</div>
			<div class="fld" v-if="usePerimeter && metric.SelectedVariable().Perimeter">
				<div class="fld-label">Mostrar perímetros</div>
				<div class="fld-value">
					<label class="mp-radio-inline">
						<input type="radio" name="perimeter" value="1" @change="metric.RefreshMap()" v-model="metric.SelectedVariable().ShowPerimeter">Sí
					</label>
					<label class="mp-radio-inline">
						<input type="radio" name="perimeter" value="0" @change="metric.RefreshMap()" v-model="metric.SelectedVariable().ShowPerimeter">No
					</label>
				</div>
			</div>
			<div class="fld" v-if="showOpacityOptions()">
				<div class="fld-label fld-label--buttons">Transparencia</div>
				<div class="fld-value">
					<div class="mp-btn-group">
						<button type="button" @click="changeOpacity('H')" class="mp-btn" :class="getActiveOpacity('H')" :aria-pressed="$ariaPressed(isOpacitySelected('H'))">
							Baja
						</button>
						<button type="button" @click="changeOpacity('M')" class="mp-btn" :class="getActiveOpacity('M')" :aria-pressed="$ariaPressed(isOpacitySelected('M'))">
							Media
						</button>
						<button type="button" @click="changeOpacity('L')" class="mp-btn" :class="getActiveOpacity('L')" :aria-pressed="$ariaPressed(isOpacitySelected('L'))">
							Alta
						</button>
					</div>
				</div>
			</div>
			<div class="fld" v-if="anyHasArea() && showGradientOptions()">
				<div class="fld-label">Ajuste poblacional</div>
				<div class="fld-value">
					<div class="mp-btn-group">
						<button type="button" @click="changeGradientOpacity('H')" class="mp-btn" :class="getActiveGradientOpacity('H')" :aria-pressed="$ariaPressed(isGradientOpacitySelected('H'))">
							Bajo
						</button>
						<button type="button" @click="changeGradientOpacity('M')" class="mp-btn" :class="getActiveGradientOpacity('M')" :aria-pressed="$ariaPressed(isGradientOpacitySelected('M'))">
							Medio
						</button>
						<button type="button" @click="changeGradientOpacity('L')" class="mp-btn" :class="getActiveGradientOpacity('L')" :aria-pressed="$ariaPressed(isGradientOpacitySelected('L'))">
							Alto
						</button>
					</div>
				</div>
			</div>
			<div class="fld" v-if="anyHasArea()">
				<div class="fld-label fld-label--buttons">Tramas simples</div>
				<div class="fld-value">
					<PatternButtons :patterns="metric.getValidSimplePatterns()" :customPattern="metric.SelectedVariable().CustomPattern"
													:defaultPattern="metric.SelectedVariable().Pattern" @change="changePattern" />
				</div>
			</div>
			<div class="fld" v-if="anyHasArea() && metric.getValidMultiplePatterns().length > 0">
				<div class="fld-label fld-label--buttons" title="Permiten mostrar varias variables a la vez">Tramas múltiples</div>
				<div class="fld-value">
					<PatternButtons :patterns="metric.getValidMultiplePatterns()" :customPattern="metric.SelectedVariable().CustomPattern"
													:defaultPattern="metric.SelectedVariable().Pattern" @change="changePattern" />
				</div>
			</div>
			<div class="fld" v-if="metric.SelectedLevel().Dataset.AreSegments">
				<div class="fld-label">Ancho</div>
				<div class="fld-value">
					<div class="mp-btn-group">
						<button type="button" @click="changeWidth(1)" class="mp-btn" :class="getActiveWidth(1)" :aria-pressed="$ariaPressed(isWidthSelected(1))">
							Fino
						</button>
						<button type="button" @click="changeWidth(2)" class="mp-btn" :class="getActiveWidth(2)" :aria-pressed="$ariaPressed(isWidthSelected(2))">
							Intermedio
						</button>
						<button type="button" @click="changeWidth(3)" class="mp-btn" :class="getActiveWidth(3)" :aria-pressed="$ariaPressed(isWidthSelected(3))">
							Grueso
						</button>
					</div>
				</div>
			</div>
		</div>
	</Modal>
</template>

<script>
import Modal from '@/map/components/popups/modal';
import PatternButtons from '@/map/components/controls/patternButtons';
import MultipleSelection from '@/map/classes/MultipleSelection';

export default {
	name: 'customize',
	components: {
		Modal,
		PatternButtons
	},
	props: [
		'backgroundColor'
	],
	data() {
		return {
			metric: null
		};
	},
	computed: {
		usePerimeter() {
			return window.SegMap.Configuration.UsePerimeter;
		}
	},
	methods: {
		isMetricSelected(key) {
			return key === this.metric.properties.SummaryMetric;
		},
		getActive(key) {
			if (this.isMetricSelected(key)) {
				return ' is-selected';
			} else {
				return '';
			}
		},
		updateShowDescriptions() {
			var value = this.metric.SelectedVariable().ShowDescriptions;
			this.metric.SetShowDescriptionsToSelectedVariableSet(value);
			this.metric.RefreshMap();
		},
		updateShowValues() {
			var value = this.metric.SelectedVariable().ShowValues;
			this.metric.SetShowValuesToSelectedVariableSet(value);
			this.metric.RefreshMap();
		},
		show(metric) {
			this.metric = metric;
			this.$refs.dialog.show();
		},
		isGradientOpacitySelected(key) {
			return key === this.metric.SelectedVariable().GradientOpacity;
		},
		getActiveGradientOpacity(key) {
			if (this.isGradientOpacitySelected(key)) {
				return ' is-selected';
			} else {
				return '';
			}
		},
		isWidthSelected(key) {
			return key === this.metric.SelectedVariable().borderWidth;
		},
		getActiveWidth(key) {
			if (this.isWidthSelected(key)) {
				return ' is-selected';
			} else {
				return '';
			}
		},
		isOpacitySelected(key) {
			return key === this.metric.SelectedVariable().Opacity;
		},
		getActiveOpacity(key) {
			if (this.isOpacitySelected(key)) {
				return ' is-selected';
			} else {
				return '';
			}
		},
		changeMetric(key) {
			this.metric.properties.SummaryMetric = key;
		},
		changePattern(key) {
			if (parseInt(this.metric.GetPattern()) !== parseInt(key)) {
				MultipleSelection.PatternChosen(this.metric, parseInt(key));
				this.metric.ApplyPatternToAll(parseInt(key));
				this.metric.RefreshMap();
			}
		},
		changeWidth(width) {
			if (this.metric.SelectedVariable().borderWidth !== width) {
				this.metric.SelectedVariable().borderWidth = width;
				this.metric.RefreshMap();
			}
		},
		changeOpacity(key) {
			if (this.metric.SelectedVariable().Opacity !== key) {
				var variables = this.metric.GetAllVariables();
				for (var n = 0; n < variables.length; n++) {
					variables[n].Opacity = key;
				}
				this.metric.UpdateOpacity(window.SegMap.frame.Zoom);
				this.metric.RefreshMap();
			}
		},
		changeGradientOpacity(key) {
			var variables = this.metric.GetAllVariables();
			var changed = false;
			for (var n = 0; n < variables.length; n++) {
				if (variables[n] !== 'N' && variables[n] !== key) {
					variables[n].GradientOpacity = key;
					changed = true;
				}
			}
			if (changed) {
				this.metric.UpdateOpacity(window.SegMap.frame.Zoom);
				this.metric.RefreshMap();
			}
		},
		showGradientOptions() {
			if (!window.SegMap.Configuration.UseGradients || this.metric.SelectedVariable().GradientOpacity === 'N') {
				return;
			}
			return (this.metric.SelectedLevel().Dataset.HasGradient);
		},
		showsLabelOptions() {
			return this.metric.SelectedLevel().HasDescriptions || !this.metric.SelectedVariable().IsSimpleCount;
		},
		showsPolygonOptions() {
			var showsPerimeter = this.usePerimeter && this.metric.SelectedVariable().Perimeter;
			return !!showsPerimeter || this.showOpacityOptions() || this.metric.SelectedLevel().Dataset.AreSegments;
		},
		showOpacityOptions() {
			if (this.anyHasArea()) {
				return true;
			}
			return this.metric.IsLocationType() && this.metric.SelectedMarker().Size === 'F';
		},
		anyHasArea() {
			var ret = false;
			this.metric.SelectedVersion().Levels.forEach(function (level) {
				if (level.HasArea && !level.Dataset.AreSegments) {
					ret = true;
				}
			});
			return ret;
		},
	},
};
</script>

<style scoped>
</style>

