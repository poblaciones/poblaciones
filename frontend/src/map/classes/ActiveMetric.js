import LocationsComposer from '@/map/composers/LocationsComposer';
import DataShapeComposer from '@/map/composers/DataShapeComposer';
import SegmentsComposer from '@/map/composers/SegmentsComposer';
import Compare from './Compare.js';
import nextLayerUid from './LayerUid';
import Vue from 'vue';

import h from '@/map/js/helper';
import err from '@/common/framework/err';
import arr from '@/common/framework/arr';
import axios from 'axios';


export default ActiveMetric;

function ActiveMetric(selectedMetric) {
	if (!selectedMetric) {
		return;
	}
	this.objs = {};
	this.objs.Segment = null;
	this.objs.composer = null;
	// Identifica a ESTA capa, no al indicador: el mismo puede estar agregado
	// dos veces mirando versiones distintas. Es la key del v-for del panel de
	// estadísticas, así que cada componente sigue a su capa aunque la lista
	// se reordene.
	this.uid = nextLayerUid();
	this.properties = selectedMetric;
	// Visibilidad de la capa, tal como la lee Visible(). Se llama igual en
	// todas las clases Active* (ActiveBoundary, ActiveLabels,
	// ActiveAnnotations), y es estado de sesión del cliente: se siembra desde
	// el payload pero después la mueve el usuario, no el servidor.
	this.visible = !!selectedMetric.Visible;
	// La partición seleccionada tiene que existir ya al construir la capa:
	// Vue observa properties recién al insertarla en la lista de métricas, y
	// no detecta propiedades agregadas después, así que elegir un valor no
	// refrescaría la UI si el servidor no la mandó en el payload.
	if (this.properties.SelectedPartition === undefined) {
		this.properties.SelectedPartition = null;
	}
	this.index = -1;
	this.IsLocked = false;
	// Capa que muestra otra variable del indicador de la capa anterior, con trama múltiple (ver MetricGroups).
	this.IsGroupMember = false;
	// Última variable que se deseleccionó desde el panel, para que su fila siga mostrándose (ver VariableChoice).
	this.LastSelectedVariableIndex = -1;
	// Modo de selección múltiple y trama de cada variable antes de activarlo (ver MultipleSelection).
	this.MultipleSelectionOn = false;
	// Una variable agregada apagada sigue en el panel (en gris y colapsada) pero no se dibuja en el mapa.
	this.IsOff = false;
	this.PatternsBeforeMultipleSelection = null;
	this.KillDuplicateds = true;
	this.overlay = null;
	// Última respuesta de GetLevelData, para no repetir el pedido al servidor
	// cuando se refresca la capa sin que cambien los parámetros de la
	// consulta (ver GetLevelData). null hasta el primer pedido.
	this.levelDataCache = null;
	this.Compare = new Compare(this);
};

ActiveMetric.prototype.GetAllLevels = function () {
	var ret = [];
	for (var n = 0; n < this.properties.Versions.length; n++) {
		ret = ret.concat(this.properties.Versions[n].Levels);
	}
	return ret;
};

ActiveMetric.prototype.GetAllVariables = function () {
	var levels = this.GetAllLevels();
	var ret = [];
	for (var n = 0; n < levels.length; n++) {
		ret = ret.concat(levels[n].Variables);
	}
	return ret;
};

ActiveMetric.prototype.drawsDensity = function () {
	return parseInt(this.GetPattern()) === ActiveMetric.DENSITY_PATTERN;
};

ActiveMetric.prototype.UpdateOpacity = function (zoom) {
	var opacity = 0.7;
	var variable = this.SelectedVariable();
	if (!variable) {
		return;
	}
	if (variable.Opacity === 'H') {
		opacity = 0.95;
	} else if (variable.Opacity === 'M' && this.drawsDensity()) {
		// Los puntos de la densidad se superponen sin mezclar colores: no necesitan suavizarse.
		opacity = 0.95;
	} else if (variable.Opacity === 'L') {
		opacity = 0.3;
	}
	if (zoom <= 17) {
		variable.CurrentOpacity = opacity;
	} else {
		variable.CurrentOpacity = opacity * 0.6;
	}

	// Resuelve la de gradientes
	var gradientOpacity = 0.65;
	if (variable.GradientOpacity === 'H') {
		gradientOpacity = 0.80;
	} else if (variable.GradientOpacity === 'L') {
		gradientOpacity = 0.3;
	} else if (variable.GradientOpacity === 'N') {
		gradientOpacity = 0;
	}
	if (zoom >= 10) {
		variable.CurrentGradientOpacity = gradientOpacity;
	} else {
		variable.CurrentGradientOpacity = gradientOpacity * 1.2;
	}
};

ActiveMetric.prototype.SelectedShowInfo = function () {
	return this.SelectedLevel().Dataset.ShowInfo;
};

ActiveMetric.prototype.SelectedMarker = function () {
	return this.SelectedLevel().Dataset.Marker;
};

ActiveMetric.prototype.Icons = function () {
	return this.SelectedVersion().Work.Icons;
};


ActiveMetric.prototype.IsLocationType = function () {
	return this.SelectedLevel().Dataset.Type === 'L';
};

ActiveMetric.prototype.CheckTileIsOutOfClipping = function () {
	return (window.SegMap.Clipping.clipping.IsUpdating !== '1');
};


ActiveMetric.prototype.SetShowDescriptionsToSelectedVariableSet = function (value) {
	return this.SetValueToSelectedVariableSet("ShowDescriptions", value, true, false);
};

ActiveMetric.prototype.SetShowValuesToSelectedVariableSet = function (value) {
	return this.SetValueToSelectedVariableSet("ShowValues", value, false, true);
};

ActiveMetric.prototype.SetValueToSelectedVariableSet = function (attribute, value, requireDescriptions, requireNotToSimpleCounts) {
	if (!this.HasSelectedVariable()) {
		return;
	}
	// Establece el valor para todas las variables con igual
	// nombre, sin importar el nivel o la serie.
	var selectedVariable = this.SelectedVariable();
	var name = selectedVariable.Name;
	for (var version of this.properties.Versions) {
		for (var level of version.Levels) {
			if (!requireDescriptions || level.HasDescriptions) {
				for (var variable of level.Variables) {
					if (!requireNotToSimpleCounts || !variable.IsSimpleCount) {
						if (variable.Name === name) {
							variable[attribute] = value;
						}
					}
				}
			}
		}
	}
};

ActiveMetric.prototype.ChangeMetricVisibility = function () {
	this.visible = !this.visible;
	this.RefreshMap();
};

// Mueve el nivel que resuelve el modo automático. Solo arrastra al nivel
// mostrado si venían acoplados: si el usuario eligió uno a mano, el zoom deja
// de cambiar lo que se ve.
ActiveMetric.prototype.ChangeAutomaticLevelIndex = function (index) {
	var isUsingMultilevel = (this.SelectedVersion().AutomaticLevelIndex
															== this.SelectedVersion().SelectedLevelIndex);

	// Cambia el level, intentando mantener la variable seleccionado.
	// La mantiene si el caption coincide.
	var variable = this.SelectedVariable();
	var name = (variable !== null ? variable.Name : null);
	this.SelectedVersion().AutomaticLevelIndex = index;
	if (isUsingMultilevel) {
		this.SelectedVersion().SelectedLevelIndex = index;
	}
	this.SetSelectedVariableByName(name);
};

// Elige la variable de la posición `index` en `level` y la lleva a las demás series por nombre, para que al
// moverse por la serie se conserve aunque las series ordenen distinto sus variables. Con el nivel de
// ubicaciones aparte solo se toca ese nivel; si no, los niveles que siguen al zoom. Una serie o un nivel
// que no tiene una variable con ese nombre queda como estaba. Con -1 (ninguna) se deselecciona en todas.
ActiveMetric.prototype.SelectVariableInAllVersions = function (level, index, onlyBottomLevel) {
	level.SelectedVariableIndex = index;
	var name = null;
	if (index >= 0) {
		name = level.Variables[index].Name;
	}
	var versions = this.properties.Versions;
	for (var v = 0; v < versions.length; v++) {
		var version = versions[v];
		if (onlyBottomLevel) {
			this.selectVariableInLevelByName(version.Levels[version.Levels.length - 1], name);
		} else {
			var zoomLevels = this.ZoomLevelsOfVersion(version);
			for (var l = 0; l < zoomLevels.length; l++) {
				this.selectVariableInLevelByName(zoomLevels[l], name);
			}
		}
	}
};

// Niveles de una serie que siguen al zoom: todos, salvo el último cuando es de ubicaciones o zonas y la serie
// tiene además niveles agregados (ese nivel va aparte).
ActiveMetric.prototype.ZoomLevelsOfVersion = function (version) {
	var lastIndex = version.Levels.length - 1;
	var lastLevelDontMultilevel = version.Levels.length > 1 && version.Levels[lastIndex].Dataset.Type !== 'D';
	if (lastLevelDontMultilevel) {
		return version.Levels.slice(0, lastIndex);
	}
	return version.Levels.slice();
};

// name === null significa ninguna variable.
ActiveMetric.prototype.selectVariableInLevelByName = function (level, name) {
	if (name === null) {
		level.SelectedVariableIndex = -1;
		return;
	}
	for (var n = 0; n < level.Variables.length; n++) {
		if (level.Variables[n].Name === name) {
			level.SelectedVariableIndex = n;
			return;
		}
	}
};

ActiveMetric.prototype.SetSelectedVariableByName = function (name) {
	var level = this.SelectedLevel();
	for (var l = 0; l < level.Variables.length; l++) {
		if (level.Variables[l].Name === name) {
			level.SelectedVariableIndex = l;
			break;
		}
	}
};

ActiveMetric.prototype.GetSelectedPartition = function () {
	var part = this.properties.SelectedPartition;
	var info = this.SelectedLevel().Partitions;
	if (info) {
		// se fija si existe el valor...
		for (var n of info.Values) {
			if (n.Value === part) {
				return part;
			}
		}
		// Si no existe, devuelve el primero
		if (info.Values.length > 0) {
			return info.Values[0].Value;
		}
	}
	return null;
};


ActiveMetric.prototype.Visible = function () {
	return this.visible && this.SelectedLevel().SelectedVariableIndex !== -1;
};

ActiveMetric.prototype.getHiddenValueLabels = function (variable) {
	var ret = '';
	var labels = this.getVariableValueLabels(variable);
	for (var n = 0; n < labels.length; n++)
		if (!labels[n].Visible) {
			ret += ',' + labels[n].Id;
		}
	if (ret.length > 0) {
		ret = ret.substring(1);
	}
	return ret;
};

ActiveMetric.prototype.getVariableValueLabels = function (variable) {
	if (this.Compare.Active) {
		if (variable.ComparableValueLabels) {
			return variable.ComparableValueLabels;
		} else {
			return [];
		}
	} else {
		return variable.ValueLabels;
	}
};

ActiveMetric.prototype.SelectVersion = function (index) {
	if (this.properties.SelectedVersionIndex + '' === index + '') {
		return;
	}
	var hadVariable = this.SelectedVariable() !== null;
	this.properties.SelectedVersionIndex = index;
	window.SegMap.Session.Content.SelectSerie(this.SelectedVersion());
	// Cada serie trae sus propios índices de nivel, así que hay que llevarla
	// al nivel fijado: sin esto la bandera está puesta pero se muestra otro.
	this.ApplyPinnedLevel();
	if (hadVariable) {
		this.SelectFirstVariableIfNone();
	}

	this.UpdateSummary();
	this.UpdateMap();
};

// Si la serie no tiene la variable que estaba elegida, elige la primera que ofrece su nivel actual (en todos los
// niveles de la serie que siguen al zoom, por nombre) para que el indicador no quede sin variable.
ActiveMetric.prototype.SelectFirstVariableIfNone = function () {
	if (this.SelectedVariable() !== null) {
		return;
	}
	var level = this.SelectedLevel();
	for (var n = 0; n < level.Variables.length; n++) {
		if (this.matchesComparableFilter(level.Variables[n])) {
			var levels = this.ZoomLevelsOfVersion(this.SelectedVersion());
			for (var l = 0; l < levels.length; l++) {
				this.selectVariableInLevelByName(levels[l], level.Variables[n].Name);
			}
			level.SelectedVariableIndex = n;
			return;
		}
	}
};

// Las capas sin comparación ofrecen todas sus variables.
ActiveMetric.prototype.matchesComparableFilter = function (variable) {
	return true;
};

// Lleva la serie activa al nivel que está fijado, si hay alguno. Devuelve si
// hubo cambio.
ActiveMetric.prototype.ApplyPinnedLevel = function () {
	var version = this.SelectedVersion();
	for (var l = 0; l < this.MultilevelCount(); l++) {
		if (version.Levels[l].Pinned) {
			if (version.SelectedLevelIndex === l && version.AutomaticLevelIndex === l) {
				return false;
			}
			var variable = this.SelectedVariable();
			var name = (variable !== null ? variable.Name : null);
			version.SelectedLevelIndex = l;
			version.AutomaticLevelIndex = l;
			this.SetSelectedVariableByName(name);
			this.CheckValidMetric();
			return true;
		}
	}
	return false;
};


ActiveMetric.prototype.GetFirstValidVersionIndexByWorkId = function (id) {
	// Prioriza el actualmente seleccionado
	if (this.SelectedVersion().Work.Id == id) {
		return this.properties.SelectedVersionIndex;
	}
	// Busca uno alternativo
	for (var l = 0; l < this.properties.Versions.length; l++) {
		if (this.properties.Versions[l].Work.Id === id) {
			return l;
		}
	}
	return -1;
};

ActiveMetric.prototype.GetVersionById = function (id) {
	var index = this.GetVersionIndex(id);
	if (index === -1) {
		return null;
	}
	return this.prop.Versions[index];
};

ActiveMetric.prototype.GetVariableById = function (variableId) {
	var versions = this.properties.Versions;
	for (var v = 0; v < versions.length; v++) {
		for (var l = 0; l < versions[v].Levels.length; l++) {
			var level = versions[v].Levels[l];
			for (var i = 0; i < level.Variables.length; i++) {
				if (level.Variables[i].Id == variableId) {
					return level.Variables[i];
				}
			}
		}
	}
	return null;
};

ActiveMetric.prototype.GetVersionIndex = function (id) {
	for (var l = 0; l < this.properties.Versions.length; l++) {
		if (this.properties.Versions[l].Version.Id === id) {
			return l;
		}
	}
	return -1;
};

ActiveMetric.prototype.SelectedVersion = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	return this.properties.Versions[this.properties.SelectedVersionIndex];
};

// Índice del nivel que el modo automático resuelve para el zoom actual. El
// nivel que efectivamente se dibuja es SelectedLevelIndex, que lo copia
// mientras el usuario no haya elegido uno a mano ni fijado ninguno. Los dos
// campos se llaman así en el payload del servidor.
ActiveMetric.prototype.AutomaticLevelIndex = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var version = this.SelectedVersion();
	return version.AutomaticLevelIndex;
};

ActiveMetric.prototype.SelectedLevelIndex = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var version = this.SelectedVersion();
	return version.SelectedLevelIndex;
};

ActiveMetric.prototype.BottomLevel = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var version = this.SelectedVersion();
	return version.Levels[version.Levels.length - 1];
};


ActiveMetric.prototype.SelectedLevelParent = function () {
	var version = this.SelectedVersion();
	if (version.SelectedLevelIndex == 0) {
		return null;
	} else {
		return version.Levels[version.SelectedLevelIndex - 1];
	}
};

ActiveMetric.prototype.SelectedLevel = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var version = this.SelectedVersion();
	return version.Levels[version.SelectedLevelIndex];
};

// Nivel que el modo automático resuelve para el zoom actual (ver
// AutomaticLevelIndex). No es necesariamente el que se está dibujando.
ActiveMetric.prototype.AutomaticLevel = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var version = this.SelectedVersion();
	return version.Levels[version.AutomaticLevelIndex];
};

ActiveMetric.prototype.HasSelectedVersion = function () {
	return this.properties !== null && this.properties.SelectedVersionIndex >= 0 && this.properties.SelectedVersionIndex < this.properties.Versions.length;
};

ActiveMetric.prototype.HasSelectedLevel = function () {
	if (this.HasSelectedVersion() === false) {
		return false;
	}
	var version = this.SelectedVersion();
	return version.SelectedLevelIndex >= 0 && version.SelectedLevelIndex < version.Levels.length;
};

ActiveMetric.prototype.HasSelectedVariable = function () {
	if (this.HasSelectedLevel() === false) {
		return false;
	}
	var level = this.SelectedLevel();
	return level.SelectedVariableIndex >= 0 && level.SelectedVariableIndex < level.Variables.length;
};

ActiveMetric.prototype.SelectedVariable = function () {
	if (this.properties === null) {
		throw new Error('No properties has been set.');
	}
	var level = this.SelectedLevel();
	if (level.SelectedVariableIndex === -1) {
		return null;
	} else {
		return level.Variables[level.SelectedVariableIndex];
	}
};

ActiveMetric.prototype.UpdateMap = function () {
	this.UpdateLevel();
	window.SegMap.Metrics.UpdateMetric(this);
	window.SegMap.InfoWindow.CheckUpdateNavigation();
	window.SegMap.SaveRoute.UpdateRoute();
};

ActiveMetric.prototype.RefreshMap = function () {
	if (this.IsDeckGLLayer()) {
		return this.UpdateMap();
	}
	this.UpdateLevel();
	if (this.overlay) {
		this.overlay.refresh();
	}
	window.SegMap.InfoWindow.CheckUpdateNavigation();
	window.SegMap.SaveRoute.UpdateRoute();
};

ActiveMetric.prototype.useTiles = function () {
	if (this.SelectedLevel().Dataset.AreSegments) {
		return true;
	} else if (this.isBaseMetric == true) {
		return false;
	} else if (this.SelectedLevel().Dataset.Type === 'L') {
		return false;
	} else {
		return true;
	}
};

ActiveMetric.prototype.CreateComposer = function () {
	var ret;
	if (this.SelectedLevel().Dataset.AreSegments) {
		ret = new SegmentsComposer(window.SegMap.MapsApi, this);
	} else if (this.SelectedLevel().Dataset.Type === 'L') {
		ret = new LocationsComposer(window.SegMap.MapsApi, this);
	} else {
		ret = new DataShapeComposer(window.SegMap.MapsApi, this);
	}
	this.objs.composer = ret;
	return ret;
};

ActiveMetric.prototype.showText = function () {
	var minZoom = this.SelectedLevel().MinZoom;
	var pattern = this.GetPattern();
	return (pattern === 2 || this.SelectedVariable().ShowValues == 1) &&
					(minZoom === null || window.SegMap.frame.Zoom >= parseInt(minZoom));
};

ActiveMetric.prototype.CreateParentInfo = function (variable, feature) {
	var parentInfo = {
		MetricId: this.properties.Metric.Id,
		MetricVersionId: this.SelectedVersion().Version.Id,
		LevelId: this.SelectedLevel().Id,
		VariableId: variable.Id,
		Id: feature.FID
	};
	if (variable.IsSequence) {
		parentInfo.LabelId = feature.LabelId;
		parentInfo.Sequence = feature.Sequence;
	}
	return parentInfo;
};

ActiveMetric.prototype.isClickeable = function () {
	var minZoom = this.SelectedLevel().MinZoom;
	return window.SegMap.frame.Zoom >= parseInt(minZoom);
};

ActiveMetric.prototype.IsFiltering = function () {
	var variable = this.SelectedVariable();
	var labels = this.getVariableValueLabels(variable);
	for (let i = 0; i < labels.length; i++) {
		var value = labels[i];
		if (!value.Visible) {
			return true;
		}
	}
	return false;
};

ActiveMetric.prototype.ResolveVariableValues = function (variable) {
	return this.Compare.Active ? variable.ComparableValueLabels : variable.ValueLabels;
};

ActiveMetric.prototype.ResolveValueLabelVisibility = function (labelId) {
	var variable = this.SelectedVariable();
	var values = this.ResolveVariableValues(variable);
	for (let i = 0; i < values.length; i++) {
		var value = values[i];
		if (value['Id'] === labelId) {
			return value.Visible;
		}
	}
	err.errMessage('ResolveVisibility', 'Label did not match on metricVersion ' + this.SelectedVersion().Version.Id + ' of ' + this.properties.Metric.Name + '. Update views and/or fileCache clear may be required (getTileData cache).');
	return false;
};

ActiveMetric.prototype.ResolveValueLabelSymbol = function (labelId) {
	var variable = this.SelectedVariable();
	var values = this.ResolveVariableValues(variable);
	for (let i = 0; i < values.length; i++) {
		var value = values[i];
		if (value['Id'] === labelId) {
			return value.Symbol;
		}
	}
	err.errMessage('ResolveSymbol', 'Label did not match on metricVersion ' + this.SelectedVersion().Version.Id + ' of ' + this.properties.Metric.Name + '. Update views and/or fileCache clear may be required.');
	return false;
};

ActiveMetric.prototype.ResolveStyle = function (variable, labelId) {
	var values = this.ResolveVariableValues(variable);
	for (let i = 0; i < values.length; i++) {
		var value = values[i];
		if (value['Id'] === labelId) {
			var fillColor = value.FillColor;
			if (this.GetPattern(variable) === 1) {
				return ({
					fillColor: 'transparent',
					strokeColor: fillColor,
					strokeOpacity: variable.CurrentOpacity,
					fillOpacity: 0,
					strokeWeight: 3,
					zIndex: 10000 - this.index,
				});
			} else {
				return ({
					fillColor: fillColor,
					fillOpacity: variable.CurrentOpacity,
					strokeWeight: 1,
					strokeColor: '#808080',
					zIndex: 10000 - this.index,
				});
			}
		}
	}
	return null;
};

ActiveMetric.prototype.GetPattern = function (variable) {
	if (!variable) {
		variable = this.SelectedVariable();
	}
	if (variable.CustomPattern === '') {
		if (parseInt(variable.Pattern) === ActiveMetric.DENSITY_PATTERN && !this.SupportsMultiplePatterns(variable)) {
			return this.patternWithoutDensity(variable);
		}
		return variable.Pattern;
	}
	if (variable.CustomPattern === ActiveMetric.DENSITY_PATTERN && !this.SupportsMultiplePatterns(variable)) {
		return this.patternWithoutDensity(variable);
	}
	return variable.CustomPattern;
};

ActiveMetric.SEMAPHORE_PATTERN = 2;

// La densidad pinta la proporción de cada entidad, atenuada por sus habitantes por km²: pide una variable en
// porcentaje (con total) de un dataset de geografías (tipo D), las únicas que traen superficie.
ActiveMetric.DENSITY_PATTERN = 13;

// Semáforo y densidad admiten mostrar varias variables a la vez (ver MetricGroups).
ActiveMetric.MULTIPLE_PATTERNS = [ActiveMetric.SEMAPHORE_PATTERN, ActiveMetric.DENSITY_PATTERN];

ActiveMetric.IsMultiplePattern = function (pattern) {
	return ActiveMetric.MULTIPLE_PATTERNS.indexOf(parseInt(pattern)) !== -1;
};

// Una variable preconfigurada con densidad en el servidor que luego no la admite (por ejemplo, porque cambió su
// normalización) se dibuja con trama plena.
ActiveMetric.prototype.patternWithoutDensity = function (variable) {
	if (parseInt(variable.Pattern) === ActiveMetric.DENSITY_PATTERN) {
		return 0;
	}
	return variable.Pattern;
};

// Criterio común a las tramas múltiples (semáforo y densidad): no tienen sentido en ubicaciones ni en conteos
// simples. level es el nivel al que pertenece la variable; sin él se usa el nivel seleccionado.
ActiveMetric.prototype.SupportsMultiplePatterns = function (variable, level) {
	if (!variable) {
		return false;
	}
	if (!level) {
		level = this.SelectedLevel();
	}
	if (!level || level.Dataset.Type !== 'D') {
		return false;
	}
	var isPercentage = Number(variable.NormalizationScale) === 100;
	return !!variable.HasTotals && !variable.IsGap && variable.Normalization !== 'M' && isPercentage;
};

// Aplica la trama elegida a todas las variables de todas las series y niveles, para que al cambiar de serie o de
// variable no parezca que se pierde la elección. Cada variable conserva su trama propia si no admite la elegida.
ActiveMetric.prototype.ApplyPatternToAll = function (key) {
	for (var v = 0; v < this.properties.Versions.length; v++) {
		var levels = this.properties.Versions[v].Levels;
		for (var l = 0; l < levels.length; l++) {
			for (var n = 0; n < levels[l].Variables.length; n++) {
				this.applyPatternToVariable(levels[l].Variables[n], key, levels[l]);
			}
		}
	}
};

ActiveMetric.prototype.applyPatternToVariable = function (variable, key, level) {
	if (ActiveMetric.IsMultiplePattern(key) && !this.SupportsMultiplePatterns(variable, level)) {
		return;
	}
	var effective = key;
	var ownPattern = parseInt(variable.Pattern);
	if (key >= 3 && key <= 5 && ownPattern >= 3 && ownPattern <= 5) {
		effective = ownPattern;
	}
	if (effective === ownPattern) {
		variable.CustomPattern = '';
	} else {
		variable.CustomPattern = effective;
	}
};
// Libera el nivel fijado en todas las versiones.
ActiveMetric.prototype.ReleasePins = function () {
	for (var v = 0; v < this.properties.Versions.length; v++) {
		for (var l = 0; l < this.properties.Versions[v].Levels.length; l++) {
			var level = this.properties.Versions[v].Levels[l];
			if (level.Pinned) {
				level.Pinned = false;
			}
		}
	}
};

// Fija el nivel de nombre dado en todas las versiones que tengan uno igual, y
// libera cualquier otro. Así el nivel fijado sobrevive al cambio de serie,
// igual que la variable seleccionada, que también se sigue por nombre.
ActiveMetric.prototype.PinLevelByName = function (name) {
	for (var v = 0; v < this.properties.Versions.length; v++) {
		var levels = this.properties.Versions[v].Levels;
		for (var l = 0; l < levels.length; l++) {
			levels[l].Pinned = (levels[l].Name === name);
		}
	}
};

// Fija un nivel concreto de la serie activa: deja de seguir al zoom y pasa a
// mostrarlo. El pin queda marcado en todas las series con un nivel de igual
// nombre, y ApplyPinnedLevel se encarga de mover los índices.
ActiveMetric.prototype.PinLevelIndex = function (index) {
	this.PinLevelByName(this.SelectedVersion().Levels[index].Name);
	this.ApplyPinnedLevel();
};

// Vuelve al modo automático: el nivel pasa a resolverse por el zoom.
ActiveMetric.prototype.ReleaseLevel = function () {
	this.ReleasePins();
	return this.UpdateLevel();
};
ActiveMetric.prototype.SetLevel = function (level) {
	for (var l = 0; l < this.SelectedVersion().Levels.length; l++) {
		var currentLevel = this.SelectedVersion().Levels[l];
		if (currentLevel == level) {
			var currentLevel = this.SelectedVersion().SelectedLevelIndex = l;
			break;
		}
	}
};

ActiveMetric.prototype.UpdateLevel = function () {
	if (this.AutomaticLevel().Pinned) {
		return false;
	}
	var l = this.CalculateProperLevel();
	if (l !== this.AutomaticLevelIndex()) {
		this.ChangeAutomaticLevelIndex(l);
		this.CheckValidMetric();
		return true;
	} else {
		return false;
	}
};

ActiveMetric.prototype.CheckValidMetric = function () {
	var metrics = this.getValidMetrics();
	var current = this.properties.SummaryMetric;
	for (var n = 0; n < metrics.length; n++) {
		if (current === metrics[n].Key) {
			return;
		}
	}
	this.properties.SummaryMetric = metrics[0].Key;
};

ActiveMetric.prototype.IsMultiLevel = function () {
	var currentVersion = this.SelectedVersion();
	return currentVersion.Levels.length > 1;
};

ActiveMetric.prototype.LastLevelDontMultilevel = function () {
	var currentVersion = this.SelectedVersion();
	return currentVersion.Levels[currentVersion.Levels.length - 1].Dataset.Type !== 'D';
};

// El indicador tiene niveles agregados y, además, un último nivel que no
// participa del multinivel (ubicaciones): el panel ofrece sus variables
// aparte, siempre disponibles, y ese nivel no se elige ni se fija por zoom.
ActiveMetric.prototype.HasSeparateBottomLevel = function () {
	return this.IsMultiLevel() && this.LastLevelDontMultilevel();
};

// Cantidad de niveles que sigue el zoom, sin contar el nivel aparte.
ActiveMetric.prototype.MultilevelCount = function () {
	var levelCount = this.SelectedVersion().Levels.length;
	if (this.HasSeparateBottomLevel()) {
		return levelCount - 1;
	}
	return levelCount;
};

ActiveMetric.prototype.CalculateProperLevel = function () {
	var currentVersion = this.SelectedVersion();
	if (!this.IsMultiLevel()) {
		return 0;
	}
	var currentLevel = null;
	var currentZoom = window.SegMap.frame.Zoom;
	var currentVersion = this.SelectedVersion();
	var validFrom = this.LevelValidFrom();
	if (currentZoom < currentVersion.Levels[validFrom].MinZoom) {
		// Si es más chico que el primero, devuelve ese
		return validFrom;
	}
	var levelCount = this.MultilevelCount();
	var last = levelCount - 1;
	if (currentZoom > currentVersion.Levels[last].MaxZoom) {
		// Si es más grande que el máximo, devuelve ese
		return last;
	}
	for (var l = validFrom; l < levelCount; l++) {
		var currentLevel = currentVersion.Levels[l];
		if (currentZoom >= currentLevel.MinZoom && currentZoom <= currentLevel.MaxZoom) {
			return l;
		}
	}
	// Trata de devolver uno válido, incluso si no está en el rango de zoom
	return levelCount - 1;
};

ActiveMetric.prototype.LevelValidFrom = function() {
	if (!window.SegMap.Clipping.HasClippingLevels()) {
		// si no hay clipping region, todos valen
		return 0;
	}
	var currentVersion = this.SelectedVersion();
	// Las ubicaciones aparte no siguen al zoom: no pueden ser el primer nivel válido.
	for (var l = 0; l < this.MultilevelCount(); l++) {
		var currentLevel = currentVersion.Levels[l];
		if (window.SegMap.Clipping.LevelMachLevels(currentLevel)) {
			return l;
		}
	}
	return 0;
};

ActiveMetric.prototype.getValidPatterns = function () {
	return this.getValidSimplePatterns().concat(this.getValidMultiplePatterns());
};

// Tramas que muestran una sola variable a la vez.
ActiveMetric.prototype.getValidSimplePatterns = function () {
	var ret = [];
	ret.push({ Key: 0, Caption: 'Pleno' });
	ret.push({ Key: 1, Caption: 'Contorno' });
	var pipeKey = 3;
	if (this.SelectedVariable()) {
		var ipattern = parseInt(this.SelectedVariable().Pattern);
		if (ipattern >= 3 && ipattern <= 5) {
			pipeKey = this.SelectedVariable().Pattern;
		}
	}
	ret.push({ Key: pipeKey, Caption: 'Cañería' });
	ret.push({ Key: 7, Caption: 'Diagonal' });
	ret.push({ Key: 8, Caption: 'Horizontal' });
	ret.push({ Key: 9, Caption: 'Diagonal invertida' });
	ret.push({ Key: 10, Caption: 'Vertical' });
	ret.push({ Key: 11, Caption: 'Puntos' });
	//ret.push({ Key: 12, Caption: 'Puntos vacíos' });
	return ret;
};

// Tramas que admiten mostrar varias variables a la vez (ver MetricGroups); solo para las variables que cumplen
// SupportsMultiplePatterns.
ActiveMetric.prototype.getValidMultiplePatterns = function () {
	var ret = [];
	if (this.SupportsMultiplePatterns(this.SelectedVariable())) {
		ret.push({ Key: ActiveMetric.DENSITY_PATTERN, Caption: 'Densidad' });
		ret.push({ Key: ActiveMetric.SEMAPHORE_PATTERN, Caption: 'Semáforo' });
	}
	return ret;
};

ActiveMetric.prototype.getValidMetrics = function (variable) {
	var delta = (this.Compare.Active ? 'Diferencia en ' : '');
	var ret = [];
	if (!variable) {
		variable = this.SelectedVariable();
	}
	ret.push({ Key: 'N', Caption: 'Cantidad' });

	// En comparación, 'I' es la diferencia entre versiones: en puntos
	// porcentuales ("Diferencia en Incidencia") o, cuando el delta es
	// proporcional (cantidades y tasas, ver Compare.UseProportionalDelta),
	// variación porcentual ("Diferencia porcentual"). Las cantidades (sin
	// totales) solo ofrecen 'I' al comparar, porque fuera de la comparación
	// su valor coincidiría con 'N'.
	if (variable && this.Compare.Active && this.Compare.UseProportionalDelta(variable) && !variable.IsGap) {
		ret.push({ Key: 'I', Caption: 'Diferencia porcentual' });
	} else if (variable && (variable.HasTotals || this.Compare.Active)) {
		ret.push({ Key: 'I', Caption: delta + 'Incidencia' });
	}

	ret.push({ Key: 'P', Caption: 'Distribución' });

	// %FIL (distribución horizontal entre categorías): solo si el indicador lo
	// habilita (lo hace la pivot vía AllowRowPercent) y la variable tiene más
	// de un ValueLabel; sin categorías el modo sería siempre 100.
	if (this.properties.AllowRowPercent && variable && variable.ValueLabels && variable.ValueLabels.length > 1) {
		ret.push({ Key: 'FIL', Caption: 'Distribución horizontal' });
	}

	if (this.SelectedLevel().HasArea && this.SelectedVariable() && !this.SelectedVariable().IsArea
				&& !this.SelectedLevel().Dataset.AreSegments) {
		ret.push({ Key: 'K', Caption: 'Área' });
		ret.push({ Key: 'A', Caption: 'Distr. de áreas' });
		ret.push({ Key: 'D', Caption: 'Densidad' });
	}
	if (variable && variable.HasTotals) {
		ret.push({ Key: 'T', Caption: delta + 'Total' });
	}
	// Cierra los grupos temáticos: cantidad | proporciones | área | total.
	// Quien las liste puede usarlo para separarlas visualmente sin conocer
	// las claves, que dependen de la variable y del indicador.
	this.markMetricGroupEnd(ret, ['N']);
	this.markMetricGroupEnd(ret, ['I', 'P', 'FIL']);
	this.markMetricGroupEnd(ret, ['K', 'A', 'D']);
	// Pone relaciones con las siguientes
	for (var n = 0; n < ret.length; n++) {
		var next = n + 1;
		if (next === ret.length) {
			next = 0;
		}
		ret[n].Next = ret[next];
		ret[n].Title = 'Métrica: ' + ret[n].Caption + ' (click para cambiar por ' + ret[next].Caption + ')';
	}
	return ret;
};

// Marca la última métrica presente del grupo como cierre. Si no hay ninguna
// (p. ej. sin área), no marca nada y el grupo desaparece sin dejar un
// separador suelto.
ActiveMetric.prototype.markMetricGroupEnd = function (metrics, keys) {
	for (var n = metrics.length - 1; n >= 0; n--) {
		if (keys.indexOf(metrics[n].Key) !== -1) {
			metrics[n].GroupEnd = true;
			return;
		}
	}
};

ActiveMetric.prototype.GetStyleColorList = function() {
	var variable = this.SelectedVariable();
	var ret = [];
	var values = this.ResolveVariableValues(variable);
	for (let i = 0; i < values.length; i++) {
		var value = values[i];
		ret.push({ cs: 'cs' + value['Id'], className: value['Id'], fillColor: value.FillColor });
	}
	return ret;
};

ActiveMetric.prototype.CurrentOpacity = function () {
	return this.SelectedVariable().CurrentOpacity;
};

ActiveMetric.prototype.GetStyleColorDictionary = function () {
	var variable = this.SelectedVariable();
	var ret = {};
	var values = this.ResolveVariableValues(variable);
	for (let i = 0; i < values.length; i++) {
		var value = values[i];
		ret[value['Id']] = value.FillColor;
	}
	return ret;
};

ActiveMetric.prototype.GetMetricData = function () {
	var currentVariableId = this.SelectedVariable().Id;
	var selectedLevel = this.SelectedLevel();

	return this.GetLevelData().then(function (list) {
		if (selectedLevel.Variables.length > 1) {
			// filtra antes de devolverlo...
			var filtered = [];
			for (var n = 0; n < list.length; n++) {
				if (list[n].VID === currentVariableId) {
					filtered.push(list[n]);
				}
			}
			return filtered;
		} else {
			return list;
		}
	});
};

// Datos crudos del nivel seleccionado (todas sus variables, sin filtrar).
// Se cachean por los parámetros de la consulta: nivel, versión, partición,
// urbanidad y recorte activo, que son los únicos de los que depende esta
// respuesta (el envelope y el zoom del encuadre no se envían: para las
// capas de puntos el filtrado por lo que se ve en el mapa es enteramente
// client-side). Así, refrescar la capa por un cambio que no toca esos
// parámetros —tildar o destildar una categoría, cambiar la variable
// seleccionada dentro del mismo nivel, etc.— no vuelve a pedirle nada al
// servidor.
ActiveMetric.prototype.GetLevelData = function () {
	var url = this.GetMetricDataService();
	var cacheKey = JSON.stringify(url.params);
	if (this.levelDataCache !== null && this.levelDataCache.key === cacheKey) {
		return this.levelDataCache.promise;
	}
	var loc = this;
	var promise = window.SegMap.Get(url.server + url.path, {
		params: url.params
	}, url.useStaticQueue).then(function (res) {
		return res.data.Data;
	});
	promise.catch(function () {
		// Un pedido fallido no queda cacheado: el próximo refresh reintenta.
		if (loc.levelDataCache !== null && loc.levelDataCache.key === cacheKey) {
			loc.levelDataCache = null;
		}
	});
	this.levelDataCache = { key: cacheKey, promise: promise };
	return promise;
};

// Las capas que no se comparan (base, anotaciones) no tienen otra serie contra la cual pedir datos.
ActiveMetric.prototype.CompareLevelForData = function () {
	return null;
};

ActiveMetric.prototype.GetMetricDataService = function (seed) {
	var useStaticQueue = window.SegMap.Configuration.StaticWorks.indexOf(this.SelectedVersion().Work.Id) !== -1;
	var server = '';

	var service = (this.isBaseMetric ? 'Base' : '');
	var compareLevel = this.CompareLevelForData();
	var path = '/services/frontend/metrics/Get' + service + 'MetricData';
	var compareLevelId = null;
	if (compareLevel !== null) {
		// Variación contra la otra serie: respuesta propia, cacheada en el servidor
		path = path + 'Compare';
		compareLevelId = compareLevel.Id;
	}

	if (useStaticQueue) {
		server = h.selectMultiUrl(window.SegMap.Configuration.StaticServer, seed);
	} else {
		server = window.host;
	}
	this.properties.EffectivePartition = this.GetSelectedPartition();
	var frame = window.SegMap.frame;
	if (this.isBaseMetric) {
		frame = h.getFrameWithoutClipping(frame);
	}
	var params = h.getLayerDataParams(this.properties, frame, compareLevelId);
	return { server: server, path: path, useStaticQueue: useStaticQueue, params: params };
};

ActiveMetric.prototype.IsDeckGLLayer = function () {
	var deckGlDisabled = (window.Use.UseDeckgl == false);
	if (!this.useTiles() && !deckGlDisabled) {
		return true;
	} else {
		return false;
	}
};


ActiveMetric.prototype.GetSubset = function (coord) {
	if (this.UseBlockedRequests()) {
		return [coord.x, coord.y];
	} else {
		return null;
	}
};

ActiveMetric.prototype.ResolveSegment = function () {
	if (this.properties == null) {
		this.objs.Segment = window.SegMap.Metrics.ClippingSegment;
	} else {
		switch (this.SelectedLevel().Dataset.Type) {
		case 'L':
			this.objs.Segment = (this.isBaseMetric ? window.SegMap.Metrics.BaseLocationsSegment : window.SegMap.Metrics.LocationsSegment);
			break;
		case 'D':
			this.objs.Segment = (this.isBaseMetric ? window.SegMap.Metrics.BaseGeoShapesSegment : window.SegMap.Metrics.GeoShapesSegment);
			break;
		case 'S':
			this.objs.Segment = (this.isBaseMetric ? window.SegMap.Metrics.BaseGeoShapesSegment : window.SegMap.Metrics.GeoShapesSegment);
			break;
		default:
			throw new Error('Unknown dataset metric type');
		}
	}
};
