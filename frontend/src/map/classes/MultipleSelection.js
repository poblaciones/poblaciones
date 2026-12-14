import ActiveMetric from './ActiveMetric';
import VariableChoice from './VariableChoice';

export default MultipleSelection;

// Modo de selección múltiple: el indicador muestra varias variables a la vez con Densidad o Semáforo. Al activarlo
// se pisa la trama y se guarda la anterior, que vuelve al desactivarlo. Tras una recarga está activo solo si hay
// variables agregadas.
function MultipleSelection() {
}

MultipleSelection.KINDS = [
	{ Key: ActiveMetric.DENSITY_PATTERN, Caption: 'Densidad' },
	{ Key: ActiveMetric.SEMAPHORE_PATTERN, Caption: 'Semáforo' },
];

// Variables ofrecidas del nivel que admiten mostrarse con otras, en el orden del nivel.
MultipleSelection.EligibleIndexes = function (metric, level) {
	var ret = [];
	var shown = VariableChoice.ShownIndexes(metric, null, level);
	for (var n = 0; n < shown.length; n++) {
		if (metric.SupportsMultiplePatterns(level.Variables[shown[n]], level)) {
			ret.push(shown[n]);
		}
	}
	return ret;
};

// El modo se ofrece si al menos dos variables del nivel lo admiten, aunque la activa sea otra.
MultipleSelection.IsViable = function (metric, level) {
	return MultipleSelection.EligibleIndexes(metric, level).length >= 2;
};

// Trama múltiple vigente en las variables que lo admiten, o -1 si ninguna la tiene.
MultipleSelection.CurrentKind = function (metric, level) {
	var eligible = MultipleSelection.EligibleIndexes(metric, level);
	if (eligible.length === 0) {
		return -1;
	}
	var pattern = parseInt(metric.GetPattern(level.Variables[eligible[0]]));
	if (ActiveMetric.IsMultiplePattern(pattern)) {
		return pattern;
	}
	return -1;
};

MultipleSelection.IsOn = function (metric, members) {
	return metric.MultipleSelectionOn || members.length > 0;
};

// Pisa la trama con Densidad (o conserva Semáforo/Densidad si ya estaba elegida) y guarda las anteriores.
MultipleSelection.Enable = function (metric) {
	var variables = metric.GetAllVariables();
	var saved = [];
	for (var n = 0; n < variables.length; n++) {
		saved.push({ variable: variables[n], customPattern: variables[n].CustomPattern });
	}
	metric.PatternsBeforeMultipleSelection = saved;
	metric.MultipleSelectionOn = true;
	if (MultipleSelection.CurrentKind(metric, VariableChoice.LevelOf(metric, null)) === -1) {
		metric.ApplyPatternToAll(ActiveMetric.DENSITY_PATTERN);
	}
	metric.RefreshMap();
};

// Quita las variables agregadas y restituye las tramas que había antes de activar el modo.
MultipleSelection.Disable = function (metric) {
	window.SegMap.Metrics.RemoveGroupMembers(metric);
	var saved = metric.PatternsBeforeMultipleSelection;
	if (saved !== null) {
		for (var n = 0; n < saved.length; n++) {
			saved[n].variable.CustomPattern = saved[n].customPattern;
		}
	}
	MultipleSelection.forget(metric);
	metric.RefreshMap();
};

// Cambia entre Densidad y Semáforo con el modo activo.
MultipleSelection.SetKind = function (metric, key) {
	if (MultipleSelection.CurrentKind(metric, VariableChoice.LevelOf(metric, null)) !== key) {
		metric.ApplyPatternToAll(key);
		metric.RefreshMap();
	}
};

// La trama la eligió el usuario en otro lugar (el popup de personalización): si no admite varias variables,
// el modo termina y la trama elegida se conserva en lugar de restituir la guardada.
MultipleSelection.PatternChosen = function (metric, key) {
	if (ActiveMetric.IsMultiplePattern(key)) {
		return;
	}
	if (metric.MultipleSelectionOn) {
		window.SegMap.Metrics.RemoveGroupMembers(metric);
		MultipleSelection.forget(metric);
	}
};

MultipleSelection.forget = function (metric) {
	metric.MultipleSelectionOn = false;
	metric.PatternsBeforeMultipleSelection = null;
};
