import h from '@/map/js/helper';
import ActiveSelectedMetric from '@/map/classes/ActiveSelectedMetric';
import ActiveBoundary from '@/map/classes/ActiveBoundary';
import err from '@/common/framework/err';
import Vue from 'vue';

export default SelectedInfoRouter;

function SelectedInfoRouter() {
};

SelectedInfoRouter.prototype.GetSettings = function() {
	return {
		blockSignature: 'l=',
		startChar: null,
		endChar: null,
		groupSeparator: ';',
		itemSeparator: '!',
		useKeyValue: true
	};
};

SelectedInfoRouter.prototype.ToRoute = function (askeyarray) {
	var segmentedMap = window.SegMap;
	var ret = [];
	for (var n = 0; n < segmentedMap.Metrics.metrics.length; n++) {
		ret.push(this.SelectedInfoToRoute(segmentedMap.Metrics.metrics[n], askeyarray));
	}
	return ret;
};


SelectedInfoRouter.prototype.SelectedInfoToRoute = function (activeSelectedMetric, askeyarray) {
	if (activeSelectedMetric.properties === null) {
		throw new Error('No properties has been set.');
	}
	var ret;
	if (activeSelectedMetric.isBoundary) {
		ret = this.SelectedBoundaryToRoute(activeSelectedMetric);
	} else {
		ret = this.SelectedMetricToRoute(activeSelectedMetric);
	}
	if (askeyarray) {
		ret = this.transformArrayListToKeyList(ret);
	}
	return ret;
};

SelectedInfoRouter.prototype.SelectedBoundaryToRoute = function (activeBoundary) {
	var ret = [];
	ret.push([activeBoundary.properties.Id]);
	ret.push(['t', 'b']); // es boundary
	ret.push(['a', activeBoundary.properties.SelectedVersionIndex, 0]);
	ret.push(['v', (activeBoundary.visible ? 1 : 0), 1]);
	ret.push(['c', this.Boolean(activeBoundary.SelectedVersion().LabelsCollapsed), '0']);
	ret.push(['d', (activeBoundary.showDescriptions ? 1 : 0), 0]);
	ret.push(['p', activeBoundary.customPattern, '']);
	ret.push(['w', this.BoundaryValueLabelsToRoute(activeBoundary), '']);
	ret.push(['h', this.Boolean(activeBoundary.ShowChart), '1']);
	ret.push(['m', activeBoundary.summaryMetric, 'N']);
	return ret;
};

// Mismo mecanismo que VariablesToRoute (visibilidad de ValueLabels de
// variable), pero sobre un único array plano de ValueLabels, sin variable de
// por medio.
SelectedInfoRouter.prototype.BoundaryValueLabelsToRoute = function (activeBoundary) {
	var valueLabels = activeBoundary.SelectedVersion().ValueLabels;
	var vals = '';
	var allVisible = true;
	for (var i = 0; i < valueLabels.length; i++) {
		if (valueLabels[i].Visible) {
			vals += '1';
		} else {
			vals += '0';
			allVisible = false;
		}
	}
	if (allVisible) {
		return '';
	}
	return this.deflateString(vals);
};

SelectedInfoRouter.prototype.SelectedMetricToRoute = function (activeSelectedMetric) {
	var ret = [];
	ret.push([activeSelectedMetric.properties.Metric.Id]);
	ret.push(['v', this.GetVersions(activeSelectedMetric), -1]);
	ret.push(['a', activeSelectedMetric.SelectedVersion().SelectedLevelIndex, 0]);
	ret.push(['q', activeSelectedMetric.SelectedVersion().AutomaticLevelIndex,
								 activeSelectedMetric.SelectedVersion().SelectedLevelIndex]);
	ret.push(['i', activeSelectedMetric.SelectedLevel().SelectedVariableIndex, 0]);
	ret.push(['k', this.GetRanking(activeSelectedMetric), '']);
	ret.push(['c', this.Boolean(activeSelectedMetric.SelectedVersion().LabelsCollapsed), '0']);

	ret.push(['m', activeSelectedMetric.properties.SummaryMetric, 'N']);
	var part = activeSelectedMetric.GetSelectedPartition();
	if (part !== '') {
		ret.push(['x', part, null]);
	}
	ret.push(['u', activeSelectedMetric.properties.SelectedUrbanity, 'N']);
	if (activeSelectedMetric.SelectedLevel().Pinned) {
		ret.push(['l', '1']);
	}

	var variable = activeSelectedMetric.SelectedVariable();
	if (variable) {
		if (variable.CustomPattern !== variable.Pattern) {
			ret.push(['p', variable.CustomPattern, '']);
		}
		ret.push(['t', variable.Opacity, 'M']);
		ret.push(['g', variable.GradientOpacity, 'M']);
		ret.push(['d', this.Boolean(variable.ShowDescriptions), '0']);
		ret.push(['s', this.Boolean(variable.ShowValues), '0']);
		ret.push(['h', this.Boolean(activeSelectedMetric.ShowChart), '1']);
		ret.push(['e', this.Boolean(variable.ShowPerimeter), '0']);

		var activeStepsState = this.activeSequences(variable);
		ret.push(['a', activeStepsState, null]);
	}
	// bloque de estado de variables. las variables van separadas por @, e indican visible y luego lista de visible de valores.
	var variablesInfo = this.VariablesToRoute(activeSelectedMetric);
	ret.push(['w', variablesInfo, '']);
	// Se agrupa con la capa anterior, del mismo indicador (ver MetricGroups). La letra «g» ya es la opacidad de
	// los gradientes.
	// Un miembro apagado (ver ActiveMetric.IsOff) se guarda con «2».
	var groupCode = '0';
	if (activeSelectedMetric.IsGroupMember) {
		groupCode = '1';
		if (activeSelectedMetric.IsOff) {
			groupCode = '2';
		}
	}
	ret.push(['j', groupCode, '0']);

	//$levelId = Params::Get('a');
	//$excludedValues = Params::Get('x');
	//$collapsed = Params::Get('c');
	//$metric = Params::Get('m');
	//$variableId = Params::Get('i');
	//$urbanity = Params::Get('u');
	return ret;
};


SelectedInfoRouter.prototype.GetVersions = function (activeSelectedMetric) {
	if (activeSelectedMetric.Compare.Active) {
		return activeSelectedMetric.Compare.SelectedVersionIndex + "," + activeSelectedMetric.properties.SelectedVersionIndex;
	} else {
		return activeSelectedMetric.properties.SelectedVersionIndex;
	}
};

SelectedInfoRouter.prototype.activeSequences = function (variable) {
	if (!variable.IsSequence) {
		return null;
	}
	var activeStepsState = '';
	for (var n = 0; n < variable.ValueLabels.length; n++) {
		var labelId = variable.ValueLabels[n].Id;
		var selected = variable.ValueLabels[n].ActiveStep;
		if (selected && selected > 1) {
			activeStepsState += "," + labelId + '@' + selected;
		}
	}
	if (activeStepsState === '') {
		return null;
	} else {
		return activeStepsState.substr(1);
	}
};

SelectedInfoRouter.prototype.transformArrayListToKeyList = function (list) {
	var ret = {};
	for (var n = 0; n < list.length; n++) {
		if (list[n].length === 1) {
			ret[''] = list[n][0];
		} else {
				ret[list[n][0]] = list[n][1];
		}
	}
	return ret;
};

SelectedInfoRouter.prototype.GetRanking = function (metric) {
	if (!metric.ShowRanking) {
		return '';
	}
	var ret = '';
	if (metric.RankingSize != 10) {
		ret += metric.RankingSize;
	}
	ret += metric.RankingDirection;
	return ret;
};

SelectedInfoRouter.prototype.ParseRanking = function (value) {
	var size = 10;
	var direction = 'D';
	var show = false;
	if (value !== null) {
		show = true;
		if (value.indexOf('A') !== -1) {
			direction = 'A';
		}
		value = value.replace('A', '');
		value = value.replace('D', '');
		if (value.length > 0) {
			size = parseInt(value);
			if (size > 50 || size < 10) {
				size = 10;
			}
		}
	}
	return { Size: size, Direction: direction, Show: show };
};

SelectedInfoRouter.prototype.Boolean = function (value) {
	return (value && value !== '0' ? '1' : '0');
};

SelectedInfoRouter.prototype.VariablesToRoute = function (activeSelectedMetric) {
	var ret = '';
	for (var v = 0; v < activeSelectedMetric.SelectedLevel().Variables.length; v++) {
		var variable = activeSelectedMetric.SelectedLevel().Variables[v];
		ret += this.Boolean(variable.Visible);
		var vals = '';
		var allVisible = true;
		for (var vl = 0; vl < variable.ValueLabels.length; vl++) {
			if (variable.ValueLabels[vl].Visible) {
				vals += '1';
			} else {
				vals += '0';
				allVisible = false;
			}
		}
		if (!allVisible) ret += this.deflateString(vals);

		if (v < activeSelectedMetric.SelectedLevel().Variables.length - 1) {
			ret += ',';
		}
	}
	return ret;
};

SelectedInfoRouter.prototype.FromRoute = function (args, updateRoute, skipRestore) {
	var infos = this.parseInfos(args);
	return this.LoadInfos(infos, updateRoute, skipRestore);
};

SelectedInfoRouter.prototype.InfosHaveComparer = function (infos) {
	for (var info of infos) {
		if (info.VersionInfo && info.VersionInfo != -1 && info.VersionInfo.indexOf(",") > 0) {
			return true;
		}
	}
	return false;
};

SelectedInfoRouter.prototype.LoadInfos= function (infos, updateRoute, skipRestore) {
	// Se fija si cambian
	var segmentedMap = window.SegMap;
	if (infos.length === 0) {
		segmentedMap.Metrics.ClearUserMetrics();
		return Promise.resolve();
	}
	var currentMetrics = this.parseInfos(this.ToRoute(true));
	// Si cambiaron, recarga todos
	// Una vez cargadas (o si no cambiaron) les setea los estados
	if (this.infosChanged(infos, currentMetrics)) {
		if (this.reorderLoadedMetrics(infos)) {
			return Promise.resolve();
		}
		var loc = this;
		// Una misma capa puede repetirse (las variables de un grupo comparten indicador): se pide una vez y
		// cada repetición recibe su propia copia.
		var requestedKeys = [];
		var requestedPositions = [];
		for (var l = 0; l < infos.length; l++) {
			var key = '' + infos[l].Id;
			if (infos[l].IsBoundary) {
				key = 'b' + key;
			}
			if (requestedKeys.indexOf(key) === -1) {
				requestedKeys.push(key);
			}
			requestedPositions.push(requestedKeys.indexOf(key));
		}
		return window.SegMap.Get(window.host + '/services/metrics/GetSelectedInfos', {
			params: { l: requestedKeys.join(',') },
		}).then(function (res) {
			segmentedMap.SaveRoute.Disabled = true;
			segmentedMap.Metrics.ClearUserMetrics();
			var locked = window.Embedded.Active;
			var used = [];
			for (var n = 0; n < infos.length; n++) {
				var selectedInfo = res.data[requestedPositions[n]];
				if (selectedInfo != null && used.indexOf(requestedPositions[n]) !== -1) {
					selectedInfo = JSON.parse(JSON.stringify(selectedInfo));
				}
				used.push(requestedPositions[n]);
				if (selectedInfo != null) {
					if (selectedInfo.IsBoundary) {
						// Es una delimitación
						var activeBoundary = new ActiveBoundary(selectedInfo);
						activeBoundary.IsLocked = locked;
						if (!skipRestore) {
							loc.RestoreBoundaryState(activeBoundary, infos[n]);
						}
						segmentedMap.Metrics.AppendStandardMetric(activeBoundary);
					} else {
						// Es un indicador
						var activeMetric = new ActiveSelectedMetric(selectedInfo, false);
						activeMetric.IsLocked = locked;
						activeMetric.IsGroupMember = !!infos[n].IsGroupMember;
						activeMetric.IsOff = !!infos[n].IsGroupMemberOff;
						if (!skipRestore) {
							loc.RestoreMetricState(activeMetric, infos[n]);
						}
						activeMetric.properties.SelectedVersionIndex = parseInt(activeMetric.properties.SelectedVersionIndex);
						activeMetric.UpdateLevel();
						segmentedMap.Metrics.AppendStandardMetric(activeMetric);
					}
				}
			}
			loc.syncGroups();
			segmentedMap.Labels.UpdateMap();
			segmentedMap.SaveRoute.Disabled = false;
			segmentedMap.InfoWindow.CheckUpdateNavigation();
			// Cargar capas desde la ruta no es una acción del usuario.
			segmentedMap.History.Rebase();
			if (updateRoute) {
				segmentedMap.SaveRoute.UpdateRoute();
			}
		}).catch(function (error) {
			err.errDialog('GetSelectedInfos', 'obtener la información para los elementos solicitados', error);
		});
	} else {
		this.restoreInfoStates(infos);
		return Promise.resolve();
	}
};

// Si las capas son las mismas y solo cambió su orden (p. ej. al deshacer un reordenamiento), las reacomoda sin
// volver a pedirlas al servidor, lo que conserva el estado de cada una. Devuelve false si no es el caso.
SelectedInfoRouter.prototype.reorderLoadedMetrics = function (infos) {
	var list = window.SegMap.Metrics;
	var pool = list.metrics.slice();
	if (pool.length !== infos.length) {
		return false;
	}
	var order = [];
	for (var n = 0; n < infos.length; n++) {
		var found = this.takeMatchingMetric(pool, infos[n]);
		if (found === null) {
			return false;
		}
		order.push(found);
	}
	for (var i = 0; i < order.length; i++) {
		list.Move(order[i], i);
	}
	this.restoreInfoStates(infos);
	return true;
};

// Entre las capas aún sin asignar, la del mismo indicador que mejor coincide con el estado: primero por ser o
// no miembro de un grupo y por la versión, luego solo por el indicador.
SelectedInfoRouter.prototype.takeMatchingMetric = function (pool, info) {
	var sameId = [];
	for (var n = 0; n < pool.length; n++) {
		var metric = pool[n];
		if (!!metric.isBoundary === !!info.IsBoundary && this.metricId(metric) + '' === info.Id + '') {
			sameId.push(metric);
		}
	}
	if (sameId.length === 0) {
		return null;
	}
	var chosen = sameId[0];
	for (var i = 0; i < sameId.length; i++) {
		if (this.matchesState(sameId[i], info)) {
			chosen = sameId[i];
			break;
		}
	}
	pool.splice(pool.indexOf(chosen), 1);
	return chosen;
};

SelectedInfoRouter.prototype.metricId = function (metric) {
	if (metric.isBoundary) {
		return metric.properties.Id;
	}
	return metric.properties.Metric.Id;
};

SelectedInfoRouter.prototype.matchesState = function (metric, info) {
	if (metric.isBoundary) {
		return true;
	}
	return !!metric.IsGroupMember === !!info.IsGroupMember && this.GetVersions(metric) + '' === info.VersionInfo + '';
};

SelectedInfoRouter.prototype.infosChanged = function (metrics, currentMetrics) {
	if (metrics.length !== currentMetrics.length) {
		return true;
	}
	for (var l = 0; l < metrics.length; l++) {
		if (metrics[l].Id !== currentMetrics[l].Id) {
			return true;
		}
	}
	return false;
};

SelectedInfoRouter.prototype.parseInfos = function (args) {
	var infos = [];
	for (var key in args) {
		var info = args[key];
		infos.push(this.parseInfo(info));
	}
	return infos;
};

SelectedInfoRouter.prototype.parseInfo = function (values) {
	var type = h.getSafeValue(values, 't', 'm');
	if (type === 'b') {
		return this.parseBoundary(values);
	} else {
		return this.parseMetric(values);
	}
};

SelectedInfoRouter.prototype.parseBoundary = function (values) {
	var id = h.getSafeValue(values, '');
	var visible = h.getSafeValue(values, 'v', 1);
	var descriptions = h.getSafeValue(values, 'd', 0);
	var versionInfo = h.getSafeValue(values, 'a', 0);
	var labelsCollapsed = h.getSafeValue(values, 'c', '0');
	var customPattern = h.getSafeValue(values, 'p', '');
	var valueLabelStates = h.getSafeValue(values, 'w', null);
	var showChart = h.getSafeValue(values, 'h', '1');
	var summaryMetric = h.getSafeValue(values, 'm', 'N');

	return {
		Id: parseInt(id),
		IsBoundary: true,
		VersionInfo: versionInfo,
		Visible: (visible ? true : false),
		ShowDescriptions: (descriptions ? true : false),
		LabelsCollapsed: (labelsCollapsed === '1'),
		CustomPattern: (customPattern === '' ? '' : parseInt(customPattern)),
		ValueLabelStates: (valueLabelStates ? this.inflateString(valueLabelStates) : ''),
		ShowChart: (showChart === '1'),
		SummaryMetric: summaryMetric,
	};
};

SelectedInfoRouter.prototype.parseMetric = function (values) {
	var id = h.getSafeValue(values, '');
	var versionInfo = h.getSafeValue(values, 'v', -1);
	var levelIndex = h.getSafeValue(values, 'a', 0);
	var automaticLevelIndex = h.getSafeValue(values, 'q', null);
	if (automaticLevelIndex === null) {
		automaticLevelIndex = levelIndex;
	}
	var variableIndex = h.getSafeValue(values, 'i', 0);
	var labelsCollapsed = h.getSafeValue(values, 'c', false);
	var summaryMetric = h.getSafeValue(values, 'm', 'N');
	var urbanity = h.getSafeValue(values, 'u', 'N');
	var partition = h.getSafeValue(values, 'x', null);
	var pinnedLevel = h.getSafeValue(values, 'l', '');
	var showDescriptions = h.getSafeValue(values, 'd', '0');
	var showPerimeter = h.getSafeValue(values, 'e', '0');
	var showValues = h.getSafeValue(values, 's', '0');
	var showChart = h.getSafeValue(values, 'h', '1');
	var activeSequencesSteps = h.getSafeValue(values, 'a', null);
	var ranking = h.getSafeValue(values, 'k', null);
	var customPattern = h.getSafeValue(values, 'p', '');
	var opacity = h.getSafeValue(values, 't', 'M');
	var gradientOpacity = h.getSafeValue(values, 'g', 'M');
	var variableStates = h.getSafeValue(values, 'w', null);
	var groupMember = h.getSafeValue(values, 'j', '0');

	return {
		Id: parseInt(id),
		VersionInfo: versionInfo,
		LevelIndex: levelIndex,
		AutomaticLevelIndex: automaticLevelIndex,
		VariableIndex: variableIndex,
		LabelsCollapsed: labelsCollapsed,
		SummaryMetric: summaryMetric,
		Partition: partition,
		Urbanity: urbanity,
		ShowDescriptions: showDescriptions,
		ShowValues: showValues,
		ShowPerimeter: showPerimeter,
		ShowRanking: this.ParseRanking(ranking)['Show'],
		ShowChart: showChart,
		RankingSize: this.ParseRanking(ranking)['Size'],
		RankingDirection: this.ParseRanking(ranking)['Direction'],
		Opacity: opacity,
		ActiveSequencesSteps: activeSequencesSteps,
		GradientOpacity: gradientOpacity,
		PinnedLevel: pinnedLevel,
		CustomPattern: (customPattern === '' ? '' : parseInt(customPattern)),
		IsGroupMember: (groupMember + '' === '1' || groupMember + '' === '2'),
		IsGroupMemberOff: (groupMember + '' === '2'),
		VariableStates: (variableStates ? this.inflateArr(variableStates.split(',')) : [])
	};
};


SelectedInfoRouter.prototype.restoreInfoStates = function (states) {
	var segmentedMap = window.SegMap;
	for (var n = 0; n < segmentedMap.Metrics.metrics.length; n++) {
		var info = segmentedMap.Metrics.metrics[n];
		var state = states[n];
		if (state.IsBoundary) {
				if (this.RestoreBoundaryState(info, state)) {
					info.UpdateMap();
			}
		} else {
			info.IsGroupMember = !!state.IsGroupMember;
			info.IsOff = !!state.IsGroupMemberOff;
			if (this.RestoreMetricState(info, state)) {
				info.UpdateMap();
			}
		}
	}
	this.syncGroups();
};

// Al restaurar, cada miembro trae su propio estado; la sincronización ajusta lo que depende del principal (por
// ejemplo, que el grupo quede oculto si el principal no tiene variable) y quita los miembros inválidos.
SelectedInfoRouter.prototype.syncGroups = function () {
	var groups = window.SegMap.Metrics.Groups();
	for (var n = 0; n < groups.length; n++) {
		if (groups[n].members.length > 0) {
			window.SegMap.Metrics.SyncGroup(groups[n].leader);
		}
	}
};

SelectedInfoRouter.prototype.RestoreBoundaryState = function (boundary, state) {
	var mapChanged = false;
	var versionIndex = parseInt(state.VersionInfo);
	if (versionIndex !== -1 && versionIndex !== boundary.properties.SelectedVersionIndex &&
		versionIndex < boundary.properties.Versions.length) {
		boundary.properties.SelectedVersionIndex = versionIndex;
		mapChanged = true;
	}
	if (state.Visible !== boundary.visible) {
		boundary.visible = state.Visible;
		mapChanged = true;
	}
	if (state.ShowDescriptions !== boundary.showDescriptions) {
		boundary.showDescriptions = state.ShowDescriptions;
		mapChanged = true;
	}
	if (state.CustomPattern !== boundary.customPattern) {
		boundary.customPattern = state.CustomPattern;
		mapChanged = true;
	}
	if (state.ShowChart !== boundary.ShowChart) {
		boundary.ShowChart = state.ShowChart;
	}
	if (state.SummaryMetric !== boundary.summaryMetric) {
		boundary.summaryMetric = state.SummaryMetric;
	}
	var version = boundary.SelectedVersion();
	if (state.LabelsCollapsed !== version.LabelsCollapsed) {
		// Vue.set, no asignación directa: mismo motivo que en
		// ActiveBoundary.UpdateSummary (Values) y boundary.vue (toggleCollapse).
		Vue.set(version, 'LabelsCollapsed', state.LabelsCollapsed);
	}
	var valueLabels = version.ValueLabels;
	if (state.ValueLabelStates.length === valueLabels.length) {
		for (var i = 0; i < valueLabels.length; i++) {
			var val = (state.ValueLabelStates.substr(i, 1) === '1');
			if (valueLabels[i].Visible !== val) {
				valueLabels[i].Visible = val;
				mapChanged = true;
			}
		}
	}
	return mapChanged;
};

SelectedInfoRouter.prototype.RestoreMetricState = function (activeSelectedMetric, state) {
	var mapChanged = false;
	var selectedMetric = activeSelectedMetric.properties;
	var versionIndex = '';
	if ((state.VersionInfo + "").indexOf(',') > 0 && activeSelectedMetric.properties.Comparable) {
		// son dos porque estaba comparando
		var parts = state.VersionInfo.split(',');
		var versionCompare = parseInt(parts[0]);
		activeSelectedMetric.Compare.Active = true;
		activeSelectedMetric.Compare.SelectedVersionIndex = versionCompare;
		versionIndex = parseInt(parts[1]);
	} else {
		// es uno
		versionIndex = parseInt(state.VersionInfo);
	}
	if (versionIndex !== -1 && versionIndex !== selectedMetric.SelectedVersionIndex &&
		versionIndex < selectedMetric.Versions.length) {
		selectedMetric.SelectedVersionIndex = versionIndex;
		mapChanged = true;
	}
	var version = selectedMetric.Versions[selectedMetric.SelectedVersionIndex];
	var levelIndex = parseInt(state.LevelIndex);
	if (levelIndex !== version.SelectedLevelIndex &&
		levelIndex < version.Levels.length) {
		version.SelectedLevelIndex = levelIndex;
		mapChanged = true;
	}
	var automaticLevelIndex = parseInt(state.AutomaticLevelIndex);
	if (automaticLevelIndex !== version.AutomaticLevelIndex &&
		automaticLevelIndex < activeSelectedMetric.MultilevelCount()) {
		version.AutomaticLevelIndex = automaticLevelIndex;
		if (state.PinnedLevel === '1') {
			activeSelectedMetric.AutomaticLevel().Pinned = true;
		}
		mapChanged = true;
	}
	var level = version.Levels[version.SelectedLevelIndex];
	var variableIndex = parseInt(state.VariableIndex);
	if (variableIndex < level.Variables.length) {
		if (variableIndex !== level.SelectedVariableIndex) {
			mapChanged = true;
		}
		// Igual que al elegir la variable en el panel: se lleva a todas las series, para que
		// al moverse por la serie se conserve.
		var isBottomApart = activeSelectedMetric.HasSeparateBottomLevel() &&
			level === version.Levels[version.Levels.length - 1];
		activeSelectedMetric.SelectVariableInAllVersions(level, variableIndex, isBottomApart);
	}
	if (state.LabelsCollapsed !== version.LabelsCollapsed) {
		version.LabelsCollapsed = state.LabelsCollapsed;
	}

	if (state.ShowRanking !== activeSelectedMetric.ShowRanking) {
		activeSelectedMetric.ShowRanking = state.ShowRanking;
	}
	if (state.ShowChart !== activeSelectedMetric.ShowChart) {
		activeSelectedMetric.ShowChart = state.ShowChart;
	}
	if (state.RankingDirection !== activeSelectedMetric.RankingDirection) {
		activeSelectedMetric.RankingDirection = state.RankingDirection;
	}
	if (state.RankingSize !== activeSelectedMetric.RankingSize) {
		activeSelectedMetric.RankingSize = state.RankingSize;
	}

	if (state.LabelsCollapsed !== version.LabelsCollapsed) {
		version.LabelsCollapsed = state.LabelsCollapsed;
	}
	if (selectedMetric.SummaryMetric !== state.SummaryMetric) {
		selectedMetric.SummaryMetric = state.SummaryMetric;
	}
	if (selectedMetric.SelectedUrbanity !== state.Urbanity) {
		selectedMetric.SelectedUrbanity = state.Urbanity;
		mapChanged = true;
	}
	if (activeSelectedMetric.GetSelectedPartition() !== state.Partition) {
		selectedMetric.SelectedPartition = state.Partition;
		mapChanged = true;
	}
	if (activeSelectedMetric.SelectedVariable()) {
		if (activeSelectedMetric.SelectedVariable().ShowDescriptions !== state.ShowDescriptions) {
			activeSelectedMetric.SetShowDescriptionsToSelectedVariableSet(state.ShowDescriptions);
			mapChanged = true;
		}
		if (activeSelectedMetric.SelectedVariable().ShowPerimeter !== state.ShowPerimeter) {
			activeSelectedMetric.SelectedVariable().ShowPerimeter = state.ShowPerimeter;
			mapChanged = true;
		}
		if (activeSelectedMetric.SelectedVariable().CustomPattern !== state.CustomPattern) {
			// Igual que al elegirla en el panel: se lleva a las demás variables, para que al cambiar de nivel o de
			// serie se conserve.
			if (state.CustomPattern === '') {
				activeSelectedMetric.SelectedVariable().CustomPattern = '';
			} else {
				activeSelectedMetric.ApplyPatternToAll(state.CustomPattern);
			}
			mapChanged = true;
		}
		if (activeSelectedMetric.SelectedVariable().ShowValues !== state.ShowValues) {
			activeSelectedMetric.SetShowValuesToSelectedVariableSet(state.ShowValues);
			mapChanged = true;
		}
	}
	if (selectedMetric.GradientOpacity !== state.GradientOpacity) {
		selectedMetric.GradientOpacity = state.GradientOpacity;
		mapChanged = true;
	}
	if (selectedMetric.Opacity !== state.Opacity) {
		selectedMetric.Opacity = state.Opacity;
		mapChanged = true;
	}
	if (state.VariableStates.length === level.Variables.length) {
		for (var v = 0; v < level.Variables.length; v++) {
			var variable = level.Variables[v];
			var st = state.VariableStates[v];
			var value = (st.substring(0, 1) === '1');
			if (variable.Visible !== value) {
				variable.Visible = value;
				mapChanged = true;
			}
			for (var lb = 0; lb < variable.ValueLabels.length; lb++) {
				var val = true;
				if (lb + 1 < st.length) {
					val = (st.substr(lb + 1, 1) === '1');
				}
				if (variable.ValueLabels[lb].Visible !== val) {
					variable.ValueLabels[lb].Visible = val;
					mapChanged = true;
				}
			}
		}
	}

	if (this.restoreSequenceActiveSteps(selectedMetric, level, state)) {
		mapChanged = true;
	}

	return mapChanged;
};

SelectedInfoRouter.prototype.addChunk = function (cad, l) {
	if (l > 4) {
		return cad + 'e' + l + 'q';
	} else {
		return cad.repeat(l);
	}
};

SelectedInfoRouter.prototype.deflateString = function (cad) {
	var ret = '';
	var buf = '';
	var len0 = 0;
	var len1 = 0;
	for (var n = 0; n < cad.length; n++) {
		if (cad[n] === '1') {
			if (len0 > 0) {
				ret += this.addChunk('0', len0);
				len0 = 0;
			}
			len1++;
		} else {
			if (len1 > 0) {
				ret += this.addChunk('1', len1);
				len1 = 0;
			}
			len0++;
		}
	}
	if (len0 > 0) {
		ret += this.addChunk('0', len0);
	} else if (len1 > 0) {
		ret += this.addChunk('1', len1);
	}
	return ret;
};

SelectedInfoRouter.prototype.inflateString = function (cad) {
	var ret = '';
	for (var n = 0; n < cad.length; n++) {
		if (cad[n] === 'e') {
			var i = cad.indexOf('q', n);
			var l = parseInt(cad.substr(n + 1, i - n - 1));
			ret += cad[n - 1].repeat(l - 1);
			n = i;
		} else {
			ret += cad[n];
		}
	}
	return ret;
};

SelectedInfoRouter.prototype.inflateArr = function (arr) {
	if (!arr) {
		return arr;
	}
	var ret = [];
	for (var n = 0; n < arr.length; n++) {
		ret.push(this.inflateString(arr[n]));
	}
	return ret;
};


SelectedInfoRouter.prototype.restoreSequenceActiveSteps = function (selectedMetric, level, state) {
	var mapChanged = false;
	if (!level || level.SelectedVariableIndex === -1) {
		return false;
	}
	var variable = level.Variables[level.SelectedVariableIndex];
	if (!variable.IsSequence) {
		return false;
	}
	if (this.activeSequences(selectedMetric) === state.ActiveSequencesSteps) {
		return false;
	}
	var parts = state.ActiveSequencesSteps.split(',');
	for (var n = 0; n < parts.length; n++) {
		var set = parts[n].split('@');
		var labelId = parseInt(set[0]);
		if (set.length > 1) {
			var sequence = parseInt(set[1]);
			for (var lb = 0; lb < variable.ValueLabels.length; lb++) {
				if (variable.ValueLabels[lb].Id === labelId) {
					variable.ValueLabels[lb].ActiveStep = sequence;
					mapChanged = true;
					break;
				}
			}
		}
	}
	return mapChanged;
};
