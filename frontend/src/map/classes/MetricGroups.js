import ActiveMetric from './ActiveMetric';
import ActiveSelectedMetric from './ActiveSelectedMetric';

export default MetricGroups;

// Con trama múltiple, cada variable adicional de un indicador es una capa clonada del principal (un miembro, con
// IsGroupMember), que el mapa, la ruta y la tabla tratan como otra capa. El grupo (el principal y los miembros que
// lo siguen en la lista) existe solo en el panel y la leyenda; lo común se copia del principal a los miembros.
function MetricGroups() {
}

MetricGroups.IsGroupable = function (metric) {
	return !metric.isBoundary && !metric.isBaseMetric && !!metric.properties && !!metric.properties.Metric;
};

MetricGroups.sameIndicator = function (leader, metric) {
	return MetricGroups.IsGroupable(leader) && MetricGroups.IsGroupable(metric) &&
		leader.properties.Metric.Id === metric.properties.Metric.Id;
};

// Arma la lista que muestra el panel: un elemento por grupo, con su principal y sus miembros. Un miembro que no
// sigue a una capa de su mismo indicador se muestra como principal de un grupo propio.
MetricGroups.Build = function (metrics) {
	var groups = [];
	var current = null;
	for (var n = 0; n < metrics.length; n++) {
		var metric = metrics[n];
		if (metric.IsGroupMember && current !== null && MetricGroups.sameIndicator(current.leader, metric)) {
			current.members.push(metric);
		} else {
			current = { leader: metric, members: [] };
			groups.push(current);
		}
	}
	return groups;
};

MetricGroups.Flatten = function (groups) {
	var ret = [];
	for (var n = 0; n < groups.length; n++) {
		ret.push(groups[n].leader);
		for (var m = 0; m < groups[n].members.length; m++) {
			ret.push(groups[n].members[m]);
		}
	}
	return ret;
};

MetricGroups.MembersOf = function (metrics, leader) {
	var groups = MetricGroups.Build(metrics);
	for (var n = 0; n < groups.length; n++) {
		if (groups[n].leader === leader) {
			return groups[n].members;
		}
	}
	return [];
};

// Crea el miembro sin insertarlo en la lista. Copia todo el estado del principal (trama, descripciones, valores,
// transparencia, serie, nivel, filtros), para que el miembro se dibuje igual aunque después el grupo se disuelva.
MetricGroups.CreateMember = function (leader, variableName) {
	var properties = JSON.parse(JSON.stringify(leader.properties));
	var member = new ActiveSelectedMetric(properties);
	member.IsGroupMember = true;
	MetricGroups.copyLayerSettings(leader, member);
	MetricGroups.SelectVariableByNameOrNone(member, variableName);
	MetricGroups.copyVariableSettings(leader, member);
	return member;
};

// Elige por nombre la variable en todos los niveles que siguen al zoom, en todas las series. Donde no hay una
// variable con ese nombre no queda ninguna: el miembro no se dibuja en ese nivel, en lugar de repetir la variable
// que tuviera el principal.
MetricGroups.SelectVariableByNameOrNone = function (metric, name) {
	var versions = metric.properties.Versions;
	for (var v = 0; v < versions.length; v++) {
		var levels = metric.ZoomLevelsOfVersion(versions[v]);
		for (var l = 0; l < levels.length; l++) {
			levels[l].SelectedVariableIndex = MetricGroups.indexOfVariable(levels[l], name);
		}
	}
};

MetricGroups.indexOfVariable = function (level, name) {
	for (var n = 0; n < level.Variables.length; n++) {
		if (level.Variables[n].Name === name) {
			return n;
		}
	}
	return -1;
};

// Nombre de la variable de un miembro en su serie actual, aunque no exista en el nivel que se está dibujando.
MetricGroups.VariableNameOf = function (metric) {
	var levels = metric.ZoomLevelsOfVersion(metric.SelectedVersion());
	for (var l = 0; l < levels.length; l++) {
		if (levels[l].SelectedVariableIndex >= 0) {
			return levels[l].Variables[levels[l].SelectedVariableIndex].Name;
		}
	}
	return null;
};

// Una variable se puede agregar como miembro si el principal tiene trama múltiple y la variable la admite.
MetricGroups.CanBeMember = function (leader, level, variable) {
	var leaderVariable = leader.SelectedVariable();
	if (!leaderVariable || leaderVariable === variable) {
		return false;
	}
	if (!ActiveMetric.IsMultiplePattern(leader.GetPattern())) {
		return false;
	}
	return leader.SupportsMultiplePatterns(leaderVariable, level) && leader.SupportsMultiplePatterns(variable, level);
};

// Un miembro deja de tener sentido si su variable no está en la serie actual, si coincide con la del principal o
// si alguno de los dos ya no admite la trama múltiple. Con el principal deseleccionado los miembros se conservan
// y se siguen dibujando: cada variable se apaga por separado.
MetricGroups.IsMemberValid = function (leader, member) {
	var name = MetricGroups.VariableNameOf(member);
	if (name === null) {
		return false;
	}
	var leaderVariable = leader.SelectedVariable();
	if (!leaderVariable) {
		return true;
	}
	if (leaderVariable.Name === name) {
		return false;
	}
	if (!ActiveMetric.IsMultiplePattern(leader.GetPattern()) || !leader.SupportsMultiplePatterns(leaderVariable)) {
		return false;
	}
	var memberVariable = member.SelectedVariable();
	if (memberVariable && !member.SupportsMultiplePatterns(memberVariable)) {
		return false;
	}
	return true;
};

// Copia al miembro lo común al grupo. Indica qué hay que actualizar en el miembro: el resumen (otra serie, otro
// nivel, otros filtros), el ranking o el dibujo.
MetricGroups.SyncMember = function (leader, member) {
	var before = MetricGroups.signatures(member);
	MetricGroups.copyLayerSettings(leader, member);
	MetricGroups.copyVersionSettings(leader, member);
	MetricGroups.copyVariableSettings(leader, member);
	var after = MetricGroups.signatures(member);
	var summaryChanged = before.summary !== after.summary;
	return {
		summaryChanged: summaryChanged,
		rankingChanged: summaryChanged || before.ranking !== after.ranking,
		mapChanged: summaryChanged || before.display !== after.display,
	};
};

MetricGroups.copyLayerSettings = function (leader, member) {
	member.visible = leader.visible && !member.IsOff;
	member.IsLocked = leader.IsLocked;
	member.ShowChart = leader.ShowChart;
	member.ShowRanking = leader.ShowRanking;
	member.RankingSize = leader.RankingSize;
	member.RankingDirection = leader.RankingDirection;
	member.Compare.Active = leader.Compare.Active;
	member.Compare.SelectedVersionIndex = leader.Compare.SelectedVersionIndex;
	var shared = ['SelectedVersionIndex', 'SummaryMetric', 'SelectedUrbanity', 'SelectedPartition', 'Opacity', 'GradientOpacity'];
	for (var n = 0; n < shared.length; n++) {
		if (leader.properties[shared[n]] !== undefined) {
			member.properties[shared[n]] = leader.properties[shared[n]];
		}
	}
};

MetricGroups.copyVersionSettings = function (leader, member) {
	var leaderVersions = leader.properties.Versions;
	var memberVersions = member.properties.Versions;
	for (var v = 0; v < leaderVersions.length; v++) {
		memberVersions[v].SelectedLevelIndex = leaderVersions[v].SelectedLevelIndex;
		memberVersions[v].AutomaticLevelIndex = leaderVersions[v].AutomaticLevelIndex;
		for (var l = 0; l < leaderVersions[v].Levels.length; l++) {
			memberVersions[v].Levels[l].Pinned = leaderVersions[v].Levels[l].Pinned;
		}
	}
};

// Las opciones de dibujo se leen de la variable del principal y se aplican a la del miembro con los mismos
// métodos que usa el panel, para respetar sus reglas (por ejemplo, descripciones solo donde el nivel las tiene).
MetricGroups.copyVariableSettings = function (leader, member) {
	var leaderVariable = leader.SelectedVariable();
	if (!leaderVariable || !member.SelectedVariable()) {
		return;
	}
	member.ApplyPatternToAll(parseInt(leader.GetPattern()));
	var variables = member.GetAllVariables();
	for (var n = 0; n < variables.length; n++) {
		variables[n].Opacity = leaderVariable.Opacity;
		variables[n].GradientOpacity = leaderVariable.GradientOpacity;
	}
	member.SetShowDescriptionsToSelectedVariableSet(leaderVariable.ShowDescriptions);
	member.SetShowValuesToSelectedVariableSet(leaderVariable.ShowValues);
	member.SetValueToSelectedVariableSet('ShowPerimeter', leaderVariable.ShowPerimeter, false, false);
	if (window.SegMap && window.SegMap.frame) {
		member.UpdateOpacity(window.SegMap.frame.Zoom);
	}
};

MetricGroups.signatures = function (member) {
	var summary = [member.visible, member.properties.SelectedVersionIndex, member.Compare.Active,
		member.Compare.SelectedVersionIndex, member.properties.SelectedUrbanity, member.properties.SelectedPartition,
		member.SelectedVersion().SelectedLevelIndex];
	var ranking = [member.ShowRanking, member.RankingSize, member.RankingDirection];
	var display = [member.properties.SummaryMetric];
	var variable = member.SelectedVariable();
	if (variable) {
		display.push(variable.CustomPattern, variable.Opacity, variable.GradientOpacity, variable.ShowDescriptions,
			variable.ShowValues, variable.ShowPerimeter);
	}
	return { summary: JSON.stringify(summary), ranking: JSON.stringify(ranking), display: JSON.stringify(display) };
};

// Resume en una cadena todo lo que el principal comparte con sus miembros. El panel la observa y, cuando cambia,
// sincroniza el grupo: así cualquier cambio del principal (botones, personalización, serie, filtros, ruta) llega a
// los miembros sin que cada punto de cambio tenga que conocer los grupos.
MetricGroups.SharedSignature = function (leader) {
	var state = [leader.visible, leader.IsLocked, leader.ShowChart, leader.ShowRanking, leader.RankingSize,
		leader.RankingDirection, leader.Compare.Active, leader.Compare.SelectedVersionIndex,
		leader.properties.SelectedVersionIndex, leader.properties.SummaryMetric, leader.properties.SelectedUrbanity,
		leader.properties.SelectedPartition];
	var versions = leader.properties.Versions;
	for (var v = 0; v < versions.length; v++) {
		state.push(versions[v].SelectedLevelIndex, versions[v].AutomaticLevelIndex);
		for (var l = 0; l < versions[v].Levels.length; l++) {
			state.push(versions[v].Levels[l].Pinned, versions[v].Levels[l].SelectedVariableIndex);
		}
	}
	var variable = leader.SelectedVariable();
	if (variable) {
		state.push(variable.Name, variable.CustomPattern, variable.Opacity, variable.GradientOpacity,
			variable.ShowDescriptions, variable.ShowValues, variable.ShowPerimeter);
	}
	return JSON.stringify(state);
};
