export default VariableChoice;

// Elección de la variable de un indicador en el panel de resumen: qué variables se ofrecen, cuál muestra la fila
// y cómo se elige o se deselecciona. La comparten el menú de variables (variableSelector) y la lista de filas
// (metricVariables).
function VariableChoice() {
}

VariableChoice.LevelOf = function (metric, fixedLevel) {
	if (fixedLevel) {
		return fixedLevel;
	}
	return metric.AutomaticLevel();
};

// Con la comparación activa solo se ofrecen las variables comparables; las ubicaciones aparte se ofrecen completas
// salvo que alguna de sus variables se pueda comparar.
VariableChoice.Shows = function (metric, fixedLevel, level, variable) {
	if (fixedLevel && !metric.LevelHasComparableVariables(level)) {
		return true;
	}
	return metric.matchesComparableFilter(variable);
};

VariableChoice.ShownIndexes = function (metric, fixedLevel, level) {
	var ret = [];
	for (var n = 0; n < level.Variables.length; n++) {
		if (VariableChoice.Shows(metric, fixedLevel, level, level.Variables[n])) {
			ret.push(n);
		}
	}
	return ret;
};

// Con varias variables en un mismo nivel se elige desde un menú. Con ubicaciones o zonas aparte las variables se
// siguen listando, porque cada bloque alterna entre niveles.
VariableChoice.UsesMenu = function (metric, fixedLevel, level) {
	return !fixedLevel && !metric.HasSeparateBottomLevel() && VariableChoice.ShownIndexes(metric, fixedLevel, level).length > 1;
};

VariableChoice.HasActive = function (metric, level) {
	return metric.SelectedLevel() === level && level.SelectedVariableIndex >= 0;
};

// Variable cuya fila se muestra con el menú: la activa o, deseleccionada, la última que lo fue.
VariableChoice.DisplayedIndex = function (metric, fixedLevel, level) {
	if (VariableChoice.HasActive(metric, level)) {
		return level.SelectedVariableIndex;
	}
	var shown = VariableChoice.ShownIndexes(metric, fixedLevel, level);
	if (shown.indexOf(metric.LastSelectedVariableIndex) !== -1) {
		return metric.LastSelectedVariableIndex;
	}
	return shown[0];
};

VariableChoice.STRIPE_MAX_COLORS = 10;
VariableChoice.STRIPE_COLOR = '#c9c9c9';
VariableChoice.STRIPE_OFF_COLOR = '#dcdcdc';

// Estilo de la barra lateral del título de una variable: los colores de sus etiquetas apilados (hasta diez, las
// primeras si hay más) o, apagada, gris.
VariableChoice.StripeStyle = function (metric, variable, off) {
	if (off) {
		return 'background-color: ' + VariableChoice.STRIPE_OFF_COLOR;
	}
	var labels = metric.getVariableValueLabels(variable);
	var colors = [];
	for (var n = 0; n < labels.length && colors.length < VariableChoice.STRIPE_MAX_COLORS; n++) {
		if (labels[n].FillColor) {
			colors.push(labels[n].FillColor);
		}
	}
	if (colors.length === 0) {
		return 'background-color: ' + VariableChoice.STRIPE_COLOR;
	}
	var stops = [];
	var step = 100 / colors.length;
	for (var i = 0; i < colors.length; i++) {
		stops.push(colors[i] + ' ' + (i * step) + '%', colors[i] + ' ' + ((i + 1) * step) + '%');
	}
	return 'background: linear-gradient(to bottom, ' + stops.join(', ') + ')';
};

// Elige la variable; si ya era la activa, la deselecciona (la fila queda para volver a elegirla). Con variables
// agregadas (hasMembers) se sincroniza el grupo.
VariableChoice.Click = function (metric, fixedLevel, level, index, hasMembers) {
	var changingLevel = metric.SelectedLevel() !== level;
	if (changingLevel) {
		metric.SetLevel(level);
	}
	if (level.SelectedVariableIndex === index && !changingLevel) {
		metric.LastSelectedVariableIndex = index;
		VariableChoice.Select(metric, fixedLevel, level, -1);
	} else {
		VariableChoice.Select(metric, fixedLevel, level, index);
	}
	if (hasMembers) {
		window.SegMap.Metrics.SyncGroup(metric);
	}
};

VariableChoice.Select = function (metric, fixedLevel, level, index) {
	metric.SelectVariableInAllVersions(level, index, !!fixedLevel);
	var variable = metric.SelectedVariable();
	if (variable) {
		window.SegMap.Session.Content.SelectVariable(variable.Id);
	}
	metric.UpdateMap();
};
