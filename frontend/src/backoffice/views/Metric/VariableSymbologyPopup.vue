<template>
	<div>
	<md-dialog :md-active.sync="showDialog">
		<md-dialog-title>{{ title }}</md-dialog-title>
		<md-dialog-content>
		<invoker ref="invoker"></invoker>
		<icon-picker-popup ref="iconPickerDialog" @iconSelected="iconSelected"></icon-picker-popup>

		<value-popup ref="valuePopup">
		</value-popup>

		<div v-if="Dataset && Variable">
		<div class="md-layout md-gutter">
			<div class="md-layout-item md-size-100" v-if="!Variable.DataColumnIsCategorical">
				<md-card>
					<md-card-content style="padding-bottom: 0px!important;">
						<div class="md-layout">
							<div class="md-layout-item md-size-100">
								<div class="separator">
										Modalidad
									</div>
								<md-radio v-model="Variable.Symbology.CutMode" :disabled="!canEdit" class="md-primary" value="S">Simple</md-radio>
								<span v-if="Variable.Data !== 'N'">
									<md-radio v-model="Variable.Symbology.CutMode" :disabled="!canEdit" class="md-primary" value="J" style="margin-left: 20px">Jenks</md-radio>
									<md-radio v-model="Variable.Symbology.CutMode" :disabled="!canEdit" class="md-primary" value="T">Ntiles</md-radio>
									<md-radio v-model="Variable.Symbology.CutMode" :disabled="!canEdit" class="md-primary" value="M">Manual</md-radio>
								</span>
								<md-radio v-model="Variable.Symbology.CutMode" class="md-primary"
													style="float: right; margin-right: 10px;"
													:disabled="!canEdit || columnsForCutColumn.length === 0"
													value="V">Categorías</md-radio>
							</div>
							<div class="md-layout-item md-size-100" style="margin-bottom: 10px;">
								<md-divider></md-divider>
							</div>
							<div class="md-layout-item md-size-100">
								<div class="mp-right-toolbar">
									<md-button class="md-icon-button" @click="copySymbology">
										<md-icon>content_copy</md-icon>
										<md-tooltip md-direction="bottom">Copiar simbología</md-tooltip>
									</md-button>
									<md-button v-if="canEdit" class="md-icon-button" @click="pasteSymbology">
										<md-icon>content_paste</md-icon>
										<md-tooltip md-direction="bottom">Pegar simbología</md-tooltip>
									</md-button>
								</div>
								<div v-if="CutMode === 'S'">
									<div class="helper">Color</div>
									<mp-color-picker :canEdit="canEdit" :ommitHexaSign="true" :canSelectIcon="Dataset.properties.Type == 'L'"
																	 @pickIconClicked="pickIconClicked(singleItem)"
																	 v-model="singleColor" style="padding-bottom: 12px;">
										<div class="iconStyle">
											<Icon v-if="singleItem.Symbol" iconMaxSize="1.2em" :symbol="singleItem.Symbol" :work="Work"  />
										</div>
										<div class="tinyCloseButton">
											<md-button v-if="singleItem.Symbol && canEdit"
																 class="md-icon-button"
																 @click.stop="removeIcon(singleItem)">
												<md-icon>close</md-icon>
												<md-tooltip md-direction="bottom">Quitar ícono</md-tooltip>
											</md-button>
										</div>
									</mp-color-picker>
								</div>
								<div v-if="CutMode === 'J' || CutMode === 'M'
									 || CutMode === 'T'">
								<div class="md-layout md-gutter">
									<div class="md-layout-item md-size-45">
										<mp-simple-text :canEdit="canEdit"
													:label="'Cantidad de ' + CategoriesLabel + ' (máx. 10)'"
													type="number"
													v-model="Variable.Symbology.Categories"
											/>
									</div>
									<div class="md-layout-item md-size-5">
										&nbsp;
									</div>
									<div class="md-layout-item md-size-35" v-if="CutMode !== 'M'">
										<mp-select-auto :canEdit="canEdit" :list="roundValues"
													label="Redondeo"
													v-model="Variable.Symbology.Round"
													:auto-value="Variable.AutoRounding"
													@auto-change="setAutoRounding"
											/>
									</div>
								</div>
							</div>
							<div v-if="CutMode === 'V'">
								<div class="md-layout md-gutter">
									<div class="md-layout-item md-size-80">
										<mp-select label='Variable de categorías' :canEdit='canEdit' style='padding-right: 40px;'
												v-model='Variable.Symbology.CutColumn'
												list-key='Id'
												:list='columnsForCutColumn'
												:render='formatColumn'
												helper='Seleccione la variable de la cual tomar las categorías'
										/>
									</div>
								</div>
							</div>
						</div>
					</div>
					</md-card-content>
				</md-card>
			</div>
			<div class="md-layout-item md-size-50" v-if="CutMode !== 'S'">
				<md-card>
					<md-card-content class="fixeHeightCard">
					<div class="md-layout">
						<div class="md-layout-item md-size-100">
							<mp-color-picker :canEdit="canEdit" :canSelectIcon="Dataset.properties.Type == 'L'"
															 :isDisabledObject="currentItem"
															 :ommitHexaSign="true" @valueChanged="pickerValueUpdated"
															 @pickIconClicked="pickIconClicked(currentItem);" :offsetY="offsetY"
															 @selected="colorSelected(currentItem.Value !== null)"
															 v-model="currentItem.FillColor" :chipVisible="false"
															 style="width: 45px; margin-left: -10px" ref="picker">

							</mp-color-picker>
							<div class="separator">
								{{ CategoriesLabel }}
							</div>
							<md-list style="overflow-y: auto; " :style="(this.CutMode === 'V' ? 'height: 156px;':'height: 185px;')">
								<md-list-item v-for="item in Variable.Values" :key="item.Id"
															:value="item.Id" class="itemSmall">

									<mp-color-picker-chip :canEdit="canEdit" :localValue="'#' + item.FillColor"
																				:isDisabledObject="item" @show="showPicker">
										<template v-if="item.Symbol">
											<div class="iconStyle iconStyleInList">
												<Icon :symbol="item.Symbol" iconMaxSize="1.2em" :work="Work" />
											</div>
											<div class="tinyCloseButton">
												<md-button v-if="canEdit" class="md-icon-button" @click.stop="removeIcon(item)">
													<md-icon>close</md-icon>
													<md-tooltip md-direction="bottom">Quitar ícono</md-tooltip>
												</md-button>
											</div>
										</template>
									</mp-color-picker-chip>


									<span class="md-list-item-text">{{ item.Caption }}</span>
									<md-button v-if="canEdit && (CutMode === 'M' || item.Value === null)" class="md-icon-button md-list-action"
														 @click="editValue(item)">
										<md-icon>edit</md-icon>
									</md-button>
</md-list-item>
							</md-list>
							<div v-if="this.CutMode === 'V'" class="md-helper-text helper" style="margin-top: 8px">
								Para agregar o modificar categorías, utilice la opción Categorías en la solapa Variables.
							</div>
						</div>
					</div>
					</md-card-content>
				</md-card>
			</div>
			<div class="md-layout-item md-size-50" v-if="CutMode !== 'S'">
				<md-card>
					<md-card-content class="fixeHeightCard">
					<div class="md-layout md-gutter">

						<div class="md-layout-item md-size-100">
							<div class="mp-right-toolbar mp-bottom-toolbar">
								<md-button v-if="canEdit" class="md-icon-button" @click="pasteColors">
									<md-icon>content_paste</md-icon>
									<md-tooltip md-direction="bottom">Pegar coloreo</md-tooltip>
								</md-button>
							</div>
							<md-field v-show="hasArea">
								<label>Estilo</label>
								<md-select :disabled="!canEdit" v-model="Variable.Symbology.Pattern">
									<md-optgroup label="Tramas simples">
										<md-option v-for='i in simplePatterns' :key='i.key' :value='i.key'>
											{{ i.value }}
										</md-option>
									</md-optgroup>
									<md-optgroup v-if="multiplePatterns.length > 0" label="Tramas múltiples (varias variables a la vez)">
										<md-option v-for='i in multiplePatterns' :key='i.key' :value='i.key'>
											{{ i.value }}
										</md-option>
									</md-optgroup>
								</md-select>
							</md-field>
						</div>

						<div class="md-layout-item md-size-100">
							<div class="helper" style="margin-bottom: -10px">Colores</div>
							<md-radio v-model="Variable.Symbology.PaletteType" :disabled="!canEdit" class="md-primary" value="P">Paleta</md-radio>
							<md-radio v-model="Variable.Symbology.PaletteType" :disabled="!canEdit" class="md-primary" value="G">Gradiente</md-radio>
						</div>

						<div class="md-layout-item md-size-100" style="position: relative;">
							<div v-if="Variable.Symbology.PaletteType === 'P'" style="margin-top: -5px;">
								<span v-if="Variable.Symbology.Rainbow !== null && Variable.Symbology.Rainbow < 15 " class="palette selectedPalette"
									:style="'background-position: 0px ' + paletteOffset(Variable.Symbology.Rainbow) + 'px;'">
								</span>
								<div v-if="Variable.Symbology.Rainbow !== null && Variable.Symbology.Rainbow !== 100 && Variable.Symbology.Rainbow >= 30" class="selectedPalette"
									v-html="renderPalette(paletteNumberToKey(Variable.Symbology.Rainbow), true)">
								</div>

								<md-field style="max-width: 265px">
									<label>Paleta</label>
									<md-select :disabled="!canEdit" v-model="Variable.Symbology.Rainbow"
														 class="paletteDropdown" ref="paletteSelect">

										<md-optgroup label="Básicas">
											<md-option v-for="palette in palettes.basicPalettes" class="max30" :key="palette.Id" :value="palette.Id">
												-<span class="palette paletteItem palettePos"
															 :style="'background-position: 0px ' + paletteOffset(palette.Id) + 'px;'">
												</span>
											</md-option>
										</md-optgroup>
										<md-optgroup label="Secuenciales">
											<md-option v-for="palette in palettes.sequential" class="max30" :key="palette.Id" :value="palette.Id">
												-<div v-html="renderPalette(palette.Caption)"></div>
											</md-option>
										</md-optgroup>
										<md-optgroup label="Divergentes">
											<md-option v-for="palette in palettes.diverging" class="max30" :key="palette.Id" :value="palette.Id">
												-<div v-html="renderPalette(palette.Caption)"></div>
											</md-option>
										</md-optgroup>
										<md-optgroup label="Nominales">
											<md-option v-for="palette in palettes.qualitative" class="max30" :key="palette.Id" :value="palette.Id">
												-<div v-html="renderPalette(palette.Caption)"></div>
											</md-option>
										</md-optgroup>
										<md-option :key="100" :value="100">Personalizada</md-option>
									</md-select>
								</md-field>
								<md-switch class="md-primary" :disabled="!canEdit" v-model="Variable.Symbology.RainbowReverse" @change="reverseCustom">
									Invertir paleta
								</md-switch>
							</div>

							<div v-show="Variable.Symbology.PaletteType === 'G'">
								<div class="helper">Rango</div>
								<mp-color-picker :canEdit="Work.CanEdit()" :ommitHexaSign="true"
																 vertical-align="top" v-model="Variable.Symbology.ColorFrom"
																 style="margin-right: -7px;"/>

								<md-button v-if="Work.CanEdit()" class="md-icon-button" @click="swapColors">
									<md-icon>swap_horiz</md-icon>
									<md-tooltip md-direction="bottom">Invertir colores del gradiente</md-tooltip>
								</md-button>

								<mp-color-picker :canEdit="Work.CanEdit()" :ommitHexaSign="true"
																 vertical-align="top" v-model="Variable.Symbology.ColorTo" />
							</div>
						</div>
					</div>
					</md-card-content>
				</md-card>
			</div>
		</div>
	</div>
		</md-dialog-content>
		<md-dialog-actions>
			<template v-if="canEdit">
				<md-button @click="hide">Cancelar</md-button>
				<md-button class="md-primary" @click="Save">Guardar</md-button>
			</template>
			<md-button v-else @click="hide">Cerrar</md-button>
		</md-dialog-actions>

		</md-dialog>
		<md-dialog-prompt
				:md-active.sync="activateNullValueLabel"
				v-model="nullValueLabel"
				md-title="Descripción"
				md-input-maxlength="50"
				md-input-placeholder="Descripción..."
				md-confirm-text="Aceptar"
				md-cancel-text="Cancelar"
				@md-confirm="updateNullValueLabel">
		</md-dialog-prompt>
	</div>
</template>


<script>

import axios from 'axios';
import f from '@/backoffice/classes/Formatter';
import IconPickerPopup from '@/backoffice/components/IconPickerPopup';
import MpColorPickerChip from '@/common/components/MpColorPickerChip';
import MpSelectAuto from '@/common/components/MpSelectAuto';
import ValuePopup from './ValuePopup.vue';
import Icon from '@/backoffice/components/Icon';
import ScaleGenerator from '@/backoffice/classes/ScaleGenerator';
import color from '@/common/framework/color';
import dom from '@/common/framework/dom';

const DEFAULT_FROM_COLOR = '0ce800';
const DEFAULT_TO_COLOR = 'fb0000';

const colorbrewer = require('colorbrewer');


export default {
  name: 'variableGroups',
  methods: {
		// Semáforo y densidad (tramas múltiples) solo se ofrecen a porcentajes que no son brechas de datasets de
		// geografías, como en el visor. Si ya está elegida se conserva, para no dejar el selector en blanco.
		isOfferedMultiplePattern(pattern) {
			if (this.Variable.Symbology.Pattern === pattern.key) {
				return true;
			}
			var isGeography = this.Dataset.properties.Type === 'D' && !this.Dataset.properties.AreSegments;
			var isPercentage = this.Variable.Normalization !== null && this.Variable.Normalization !== 'M'
				&& Number(this.Variable.NormalizationScale) === 100;
			return isGeography && isPercentage && !this.Variable.IsGap;
		},
		// El interruptor de modo automático vive en la variable, no en la simbología: es una
		// preferencia de edición y no un atributo del esquema de colores.
		//
		// Se asigna con $set y no por asignación directa porque la propiedad puede no venir
		// en el objeto que envía el servidor: en ese caso Vue no la haría reactiva, el valor
		// quedaría guardado pero la vista nunca se enteraría del cambio.
		setAutoRounding(value) {
			this.$set(this.Variable, 'AutoRounding', value);
			if (value) {
				// Al activarlo hay que regenerar para que el paso de redondeo se recalcule en
				// el acto; al desactivarlo se conserva el que estaba aplicado.
				this.RegenCategories();
			}
		},
		swapColors() {
			var t = this.Variable.Symbology.ColorFrom;
			this.Variable.Symbology.ColorFrom = this.Variable.Symbology.ColorTo;
			this.Variable.Symbology.ColorTo = t;
		},
		pickIconClicked(item) {
			this.lastPickerClicked = item;
			this.$refs.iconPickerDialog.show(item.Symbol);
		},
		iconSelected(selectedIcon) {
			this.lastPickerClicked.Symbol = selectedIcon;
			this.listItem.Symbol = selectedIcon;
		},
		pickerValueUpdated() {
			this.listItem.Symbol = this.currentItem.Symbol;
			this.listItem.FillColor = this.currentItem.FillColor;
			this.listItem.Value = this.currentItem.Value;
			this.listItem.Visible = this.currentItem.Visible ;
		},
		copySymbology() {
			// Prepara la info
			var data = this.Dataset.ScaleGenerator.CopySymbology(this.Variable, this.singleColor, this.customColors);
			// Listo
			var text = JSON.stringify(data);
			// La copia
			window.Db.ServerClipboardCopy(text);
		},
		pasteSymbology() {
			var loc = this;
			window.Db.ServerClipboardPaste().then(function(data) {
				if (data.text === null) {
					alert('No hay valores disponibles. Para pegar una simbología debe realizar \'copiar simbología\' en otro indicador.');
				} else {
					var newClone = f.clone(loc.Variable);
					var newData = JSON.parse(data.text);
					loc.Dataset.ScaleGenerator.ApplySymbology(loc.Level, newClone, newData);
					var keepOriginalVariable = loc.originalVariable;
					loc.receiveVariable(newClone);
					loc.originalVariable = keepOriginalVariable;
					loc.RegenCategories();
				}
			});
		},
		pasteColors() {
			var loc = this;
			window.Db.ServerClipboardPaste().then(function(data) {
				if (data.text === null) {
					alert('No hay valores disponibles. Para pegar el coloreo debe copiar la simbología de otro indicador.');
				} else {
					loc.Dataset.ScaleGenerator.ApplyColors(loc.Level, loc.Variable, JSON.parse(data.text));
					if (loc.Variable.Symbology.CustomColors) {
						loc.customColors = JSON.parse(loc.Variable.Symbology.CustomColors);
					} else {
						loc.customColors = [];
					}
					loc.RegenCategories();
				}
				});
		},
		formatColumn(column) {
			return f.formatColumn(column);
		},
		editValue(item) {
			var n = this.Variable.Values.indexOf(item);
			var previous = (n === 0 || this.Variable.Values[n - 1].Value === null ? null : this.Variable.Values[n - 1]);
			var isLast = (n === this.Variable.Values.length - 1);
			var isNull = (item.Value === null);
			if (isNull) {
				this.nullValueLabel = item.Caption;
				this.activateNullValueLabel = true;
			} else {
				this.$refs.valuePopup.show(this.Variable, this.customColors, item, previous, isLast);
			}
		},
		removeIcon(item) {
			item.Symbol = null;
		},
		updateNullValueLabel() {
			this.Variable.Values[0].Caption = this.nullValueLabel;
		},
		colorSelected(switchToCustom) {
			var hasNulls = (this.Variable.Values.length > 0 && this.Variable.Values[0].Value === null);
			var nullOffset = (hasNulls ? 1 : 0);
			for(var n = nullOffset; n < this.Variable.Values.length; n++) {
				this.customColors[n - nullOffset] = this.Variable.Values[n].FillColor;
			}
			if (switchToCustom) {
				this.Variable.Symbology.Rainbow = 100;
				this.Variable.Symbology.PaletteType = 'P';
			}
		},
		RegenCategories() {
			this.Variable.Symbology.CustomColors = JSON.stringify(this.customColors);
			return this.Dataset.ScaleGenerator.RegenVariableCategories(this.Level, this.Variable);
		},
		paletteOffset(paletteId) {
			return -(paletteId * 32);
		},
		showPicker(item, offsetY) {
			this.offsetY = offsetY;
			this.listItem = item;
			this.currentItem.Symbol = item.Symbol;
			this.currentItem.Value = item.Value;
			this.currentItem.FillColor = item.FillColor;
			this.currentItem.Visible = item.Visible;
			this.$refs.picker.show();
		},
		show(level, variable) {
			// Se pone visible
			this.Level = level;
			this.singleColor = color.GetRandomDefaultColor();
			this.singleItem = { Symbol: null };
			this.receiveVariable(variable);
			this.checkDefaults();
			this.showDialog = true;
		},
		receiveVariable(variable) {
			this.originalVariable = variable;
			this.Variable = f.clone(variable);
			if (this.Variable.Symbology.CustomColors) {
				this.customColors = JSON.parse(this.Variable.Symbology.CustomColors);
			} else {
				this.customColors = [];
			}
			if (this.Variable.Data === 'N' && (this.CutMode === "J" || this.CutMode === "T" || this.CutMode === "M")) {
				this.Variable.Symbology.CutMode = 'S';
			}
			if (this.CutMode === 'S') {
				if (this.Variable.Values.length > 0) {
					this.singleColor = this.Variable.Values[0].FillColor;
				}
			}
		},
		reverseCustom() {
			if (this.Variable.Symbology.PaletteType === 'P' && this.Variable.Symbology.Rainbow === 100) {
				// Invierte los colores, excluyendo la categoría de nulos
				var items = this.Variable.Values.filter(function (v) { return v.Value !== null; });
				for(var n = 0; n < items.length / 2; n++) {
					var target = (items.length - 1) - n;
					var tmp = items[n].FillColor;
					items[n].FillColor = items[target].FillColor;
					items[target].FillColor = tmp;
				}
				this.colorSelected();
			}
		},
		checkDefaults() {
			if (this.Variable.Symbology.ColorFrom === null) {
				this.Variable.Symbology.ColorFrom = DEFAULT_FROM_COLOR;
				this.Variable.Symbology.ColorTo = DEFAULT_TO_COLOR;
			}
			if (this.CutMode === null) {
				this.Variable.Symbology.CutMode = 'S';
			}
		},
		hide() {
			this.showDialog = false;
		},
		ValidateRepetedRanges() {
			var known = {};
			for (var i = 0; i < this.Variable.Values.length; i++) {
				var v = this.Variable.Values[i];
				if (known[v.Value]) {
					return v.Value + ' - ' + v.Caption;
				}
				known[v.Value] = true;
			}
			return '';
		},
		ValidateIncreasing() {
			if (this.CutMode === 'V' ||
				this.CutMode === 'S') {
				return true;
			}
			var last = null;
			for (var i = 0; i < this.Variable.Values.length; i++) {
				var v = this.Variable.Values[i];
				if (v.Value !== null && last !== null &&
						v.Value < last) {
						alert('Los rangos deben encontrarse en orden creciente y no superponerse.');
						return false;
				}
				last = v.Value;
			}
			return true;
		},
		ValidateRanges() {
			// Valida si hay mayores a uno posterior
			if (!this.ValidateIncreasing()) {
				return false;
			}
			// Valida si hay dos values iguales
			var val = this.ValidateRepetedRanges();
			if (val === '') {
				return true;
			}
			var text = '';
			if (this.CutMode === 'V') {
				alert ('Dos etiquetas de valores refieren al mismo valor (' + val + ').');
			} else {
				alert ('Dos rangos de valores se superponen (' + val + ').');
			}
			return false;
		},
		Save() {
			if (this.Variable.Data === null) {
				alert("Debe indicar una variable para el valor para la fórmula.");
				this.currentTab = 'tab-formula';
				return;
			}
			if (!this.ValidateRanges()) {
				return;
			}
			var loc = this;
			this.Variable.Symbology.CustomColors = JSON.stringify(this.customColors);
			if (this.CutMode === 'S') {
				var caption = 'Total';
				var color = this.singleColor;
				if (this.Variable.Values.length === 0) {
					var value = ScaleGenerator.CreateValue(caption, 1, color, 1);
					this.Variable.Values.push(value);
				}
				this.Variable.Values[0].Caption = caption;
				this.Variable.Values[0].FillColor = color;
			}

			if (JSON.stringify(this.originalVariable) === JSON.stringify(this.Variable)) {
				loc.hide();
			} else {
				this.$refs.invoker.doSave(this.Dataset,
						this.Dataset.UpdateVariable, this.Level, this.Variable).then(function() {
						loc.hide();
						});
			}
		},
		DisplayError(errMessage) {
			this.error = 'El proceso no ha podido ser completado. ' + errMessage;
		},
		paletteNumberToKey(n) {
			return this.Dataset.ScaleGenerator.paletteNumberToKey(n);
		},
		renderPalette(item, skipPalettePos) {
			var palette = colorbrewer.default[item];
			var html = "<div style='display: flex;' class='paletteItem" + (skipPalettePos ? "" : " palettePos") + "'>";
			var keys = Object.keys(palette);
			var last = keys[keys.length - 1];
			var width = 240;
			var elements = palette[last];
			var size = width / elements.length;
			for (var n = 0; n < elements.length; n++) {
				html += "<div style='height: 25px; width: " + size + "px; background-color: " + elements[n] + "'></div>";
			}
			return html + "</div>";
		}
  },
	mounted() {
		var ret = require('@/common/assets/palette.png').default;
		var css1 = dom.getCssRule(document, '.palette');
		css1.style.backgroundImage = 'url(' + ret + ')';
	},
	computed: {
	 Dataset() {
			return window.Context.CurrentDataset;
		},
		Work() {
			return window.Context.CurrentWork;
		},
		hasArea() {
			var datasetHasAreas = this.Dataset.properties.Type !== 'L';
			return datasetHasAreas && !this.Dataset.properties.AreSegments;
		},
		canEdit() {
			if (this.Work) {
				return this.Work.CanEdit();
			} else {
				return false;
			}
		},
		title() {
			if (this.Level) {
				return this.Level.MetricVersion.Metric.Caption;
			} else {
				return '';
			}
		},
		CutMode() {
			return this.Variable.Symbology.CutMode;
		},
		// El servidor puede enviar el booleano como 0/1, y la propiedad puede no venir en
		// variables anteriores a su incorporación: en ese caso vale el default de la
		// entidad, que es modo automático.
		IsAutoRounding() {
			var value = this.Variable.AutoRounding;
			if (value === undefined || value === null) {
				return true;
			}
			return value === true || value === 1 || value === '1';
		},
		columnsForCutColumn() {
			return this.Dataset.GetColumnsForCutColumn();
		},
		CategoriesLabel() {
			return (this.CutMode === 'V' ? 'categorías' : 'cortes');
		},
		roundValues () {
			return [
				{ Id: '1000', Caption: '1000' },
				{ Id: '100', Caption: '100' },
				{ Id: '10', Caption: '10' },
				{ Id: '5', Caption: '5' },
				{ Id: '2.5', Caption: '2,5' },
				{ Id: '0', Caption: 'Ninguno' },
				{ Id: '1', Caption: '#' },
				{ Id: '0.1', Caption: '#,#' },
				{ Id: '0.01', Caption: '#,##' },
				{ Id: '0.001', Caption: '#,###' },
				];
		},
		palettes() {
			return this.Dataset.ScaleGenerator.Palettes;
		},
		simplePatterns() {
			return [{ value: 'Pleno', key: 0 },
							{ value: 'Contorno', key: 1 },
							{ value: 'Cañería de agua', key: 3  },
							{ value: 'Cañería de cloaca', key: 4 },
							{ value: 'Cañería de gas', key: 5 },
							//{ value: 'Tendido eléctrico', key: 6 },
							{ value: 'Diagonal', key: 7 },
							{ value: 'Horizontal', key: 8 },
							{ value: 'Diagonal invertida', key: 9 },
							{ value: 'Vertical', key: 10 },
							{ value: 'Puntos', key: 11 }];
		},
		multiplePatterns() {
			return [{ value: 'Semáforo', key: 2 },
							{ value: 'Densidad', key: 13 }].filter(this.isOfferedMultiplePattern);
		}
	},
	components: {
		ValuePopup,
		Icon,
		IconPickerPopup,
		MpColorPickerChip,
		MpSelectAuto
	},
	data() {
		return {
			currentItem: {
				Value: null, Symbol: '', Visible: true
			},
			listItem: null,
			offsetY: 0,
			Level: null,
			Variable: null,
			showDialog: false,
			activateNullValueLabel: false,
			lastPickerClicked: null,
			nullValueLabel: '',
			isOpen: false,
			originalVariable: null,
			customColors: [],
			singleColor: color.GetRandomDefaultColor(),
			singleItem: { Symbol: null }
		};
	},
	watch: {
		'Variable.Symbology.CutMode'() {
			this.RegenCategories();
		},

		'Variable.Symbology.CutColumn'() {
			this.RegenCategories();
		},
		'Variable.Symbology.Categories'() {
			if (this.Variable.Symbology.Categories > 10) {
				this.Variable.Symbology.Categories = 10;
			} else if (this.Variable.Symbology.Categories < 2) {
				this.Variable.Symbology.Categories = 2;
			}
			this.RegenCategories();
		},
		'Variable.Symbology.Round'() {
			// En modo automático el paso lo fija el propio generador al construir la escala,
			// de modo que regenerar acá volvería a disparar el mismo cambio.
			if (!this.IsAutoRounding) {
				this.RegenCategories();
			}
		},
		'Variable.Symbology.ColorFrom'() {
			if (this.Variable.Symbology.PaletteType === 'G') {
				this.RegenCategories();
			}
		},
		'Variable.Symbology.ColorTo'() {
			if (this.Variable.Symbology.PaletteType === 'G') {
				this.RegenCategories();
			}
		},
		'Variable.Symbology.PaletteType'() {
			if (this.Variable.Symbology.CutMode !== 'S') {
				this.RegenCategories();
			}
		},
		'Variable.Symbology.Rainbow'() {
			if (this.Variable.Symbology.PaletteType === 'P') {
				this.RegenCategories();
			}
		},
		'Variable.Symbology.RainbowReverse'() {
			this.RegenCategories();
		},
	}
};
</script>

<style lang="scss">
.selectedPalette {
	z-index: 10;
	pointer-events: none;
	position: absolute;
	height: 27px;
	overflow: hidden;
	width: calc(100% - 48px);
	top: 20px;
}

.palettePos {
	position: absolute;
	top: 4px;
}

.paletteItem {
	border: 1px solid #dadada;
	width: 240px;
}

.palette {
	background-image: url('~@/common/assets/palette.png');
	height: 27px;
	background-size: 240px 480px;
	background-repeat: repeat-y;
}

.itemSmall {
height: 36px;
}
	.iconStyleInList {
		padding-top: 3px;
		margin-top: -0.05rem;
	}
	.iconStyle {
		text-align: center;
		font-size: .8em;
		margin-left: 0.0rem;
		margin-top: -0.1rem;
		color: #505050;
		text-shadow: 0.5px 0.5px 0.5px #e8e8e8, -0.5px -0.5px 0.5px #e8e8e8;
	}
	.fixeHeightCard {
		height: 250px;
	}

.md-select-menu {
	width: 295px!important;
}

.max30 {
	height: 35px;
}
.tinyCloseButton {
	position: absolute;
	transform: scale(0.6);
	left: .43rem;
	top: -1.5rem;
}
.paletteDropdown md-select-menu md-menu-content-bottom-start md-menu-content-small md-menu-content {
		width: 100px!important;
	}
	.md-list-item-text {
				font-size: 15px

	}
</style>

