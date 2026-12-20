import axios from 'axios';
import axiosClient from '@/common/js/axiosClient';
import arr from '@/common/framework/arr';
import str from '@/common/framework/str';
import f from '@/backoffice/classes/Formatter';

export default LevelGenerator;

function LevelGenerator(dataset) {
	this.Dataset = dataset;
	this.Messages = [];
	this.RowCountIsMeaningful = false;
	this.QuantityIncluded = false;
};

LevelGenerator.prototype.ClearMessages = function () {
	this.Messages = [];
};

LevelGenerator.prototype.HasMessages = function () {
	return this.Messages.length > 0;
};

LevelGenerator.prototype.CompleteLevel = function (metricVersion) {
	this.ClearMessages();

	// averigua el level dentro de ese work desde work.MetricVersions
	var loc = this;
	return this.Dataset.Work.GetHighestLevelForVersion(metricVersion).then(function (sourceLevel) {
		return loc.CompleteLevelFrom(sourceLevel).then(function (ret) {
			// Pone el alerta con la suma de mensajes si es necesario
			if (loc.HasMessages()) {
				window.alert('Algunas de las variables del indicador no tienen su variable homónima: \n\n' +
					loc.Messages.join('\n') + '\n\nProcure revisar las definiciones de variables para este nivel.');
			}
			return ret;
		});
	});
};

// Crea en el dataset actual un nivel equivalente a sourceLevel, con sus variables migradas por nombre.
LevelGenerator.prototype.CompleteLevelFrom = function (sourceLevel) {
	var loc = this;
	return this.CreateLevel(sourceLevel.MetricVersion).then(function (level) {
		// Lo graba
		return loc.Dataset.UpdateMetricVersionLevel(level).then(function () {
			// Traslada las variables y las graba
			return loc.CreateVariables(level, sourceLevel);
		});
	});
};

// Replica en el dataset actual (sumarizado) los niveles de indicadores de sourceDataset.
// De cada nivel se trasladan las variables que pueden calcularse con las columnas sumadas; si ninguna
// puede, el nivel no se crea. Con un origen de ubicaciones o formas el conteo de filas pierde sentido:
// los conteos simples se consideran incluidos en el indicador Cantidad y los demás que lo usan se omiten.
// Devuelve { created: [], partial: [{ caption, omitted: [{ caption, reason }] }],
//            skipped: [{ caption, reason }], subsumed: [], fixedCuts: [] }.
LevelGenerator.prototype.SummarizeLevels = async function (sourceDataset, quantityIncluded) {
	var ret = { created: [], partial: [], skipped: [], subsumed: [], fixedCuts: [] };
	this.RowCountIsMeaningful = (sourceDataset.properties.Type === 'D');
	this.QuantityIncluded = !!quantityIncluded;
	var sourceLevels = sourceDataset.MetricVersionLevels;
	for (var n = 0; n < sourceLevels.length; n++) {
		await this.SummarizeLevel(sourceLevels[n], ret);
	}
	return ret;
};

LevelGenerator.prototype.SummarizeLevel = async function (sourceLevel, result) {
	var caption = this.GetLevelCaption(sourceLevel);
	var split = this.SplitVariables(sourceLevel);
	if (split.kept.length > 0) {
		this.ClearMessages();
		await this.CompleteLevelFrom(this.BuildReducedLevel(sourceLevel, split.kept));
		result.created.push(caption);
		if (split.omitted.length > 0) {
			result.partial.push({ caption: caption, omitted: split.omitted });
		}
		if (this.HasFixedCuts({ Variables: split.kept })) {
			result.fixedCuts.push(caption);
		}
	} else if (this.AllSubsumed(split.omitted)) {
		result.subsumed.push(caption);
	} else {
		result.skipped.push({ caption: caption, reason: 'ninguna de sus variables pudo trasladarse' });
	}
};

// Separa las variables del nivel en las que se trasladan y las que no, con el motivo de cada omisión.
LevelGenerator.prototype.SplitVariables = function (level) {
	var split = { kept: [], omitted: [] };
	for (var v = 0; v < level.Variables.length; v++) {
		var variable = level.Variables[v];
		var reason = this.FindVariableBlocker(variable);
		if (reason === null) {
			split.kept.push(variable);
		} else {
			split.omitted.push({ caption: variable.Caption, reason: reason, subsumed: reason === LevelGenerator.SUBSUMED_REASON });
		}
	}
	return split;
};

LevelGenerator.prototype.AllSubsumed = function (omitted) {
	if (omitted.length === 0) {
		return false;
	}
	for (var n = 0; n < omitted.length; n++) {
		if (!omitted[n].subsumed) {
			return false;
		}
	}
	return true;
};

// El nivel reducido conserva una variable por defecto aunque la original se haya omitido.
LevelGenerator.prototype.BuildReducedLevel = function (sourceLevel, keptVariables) {
	var variables = keptVariables.slice();
	if (!this.HasDefaultVariable(variables)) {
		variables[0] = Object.assign({}, variables[0], { IsDefault: true });
	}
	return { MetricVersion: sourceLevel.MetricVersion, Variables: variables };
};

LevelGenerator.prototype.HasDefaultVariable = function (variables) {
	for (var v = 0; v < variables.length; v++) {
		if (variables[v].IsDefault) {
			return true;
		}
	}
	return false;
};

LevelGenerator.SUBSUMED_REASON = 'es un conteo simple, incluido en el indicador Cantidad';

LevelGenerator.prototype.GetLevelCaption = function (level) {
	var metric = level.MetricVersion.Metric;
	var versionCaption = level.MetricVersion.Caption;
	if (versionCaption) {
		return metric.Caption + ' (' + versionCaption + ')';
	}
	return metric.Caption;
};

LevelGenerator.prototype.HasFixedCuts = function (level) {
	for (var v = 0; v < level.Variables.length; v++) {
		if (level.Variables[v].Symbology.CutMode === 'M') {
			return true;
		}
	}
	return false;
};

// Devuelve el motivo por el que la variable no puede replicarse, o null si puede.
LevelGenerator.prototype.FindVariableBlocker = function (variable) {
	if (!this.RowCountIsMeaningful && this.QuantityIncluded && this.IsSimpleCount(variable)) {
		return LevelGenerator.SUBSUMED_REASON;
	}
	if (!this.RowCountIsMeaningful && (variable.Data === 'N' || variable.Normalization === 'N')) {
		return 'usa el conteo de filas, que se pierde al sumarizar';
	}
	if (variable.FilterValue !== null && variable.FilterValue !== undefined) {
		return 'filtra por un valor de categoría';
	}
	var symbology = variable.Symbology;
	var usedColumns = [variable.DataColumn, variable.NormalizationColumn, symbology.SequenceColumn];
	if (symbology.CutMode === 'V') {
		usedColumns.push(symbology.CutColumn);
	}
	for (var c = 0; c < usedColumns.length; c++) {
		if (usedColumns[c] && !this.ExistsColumn(usedColumns[c])) {
			return 'requiere la variable \'' + usedColumns[c].Variable + '\', que no se trasladó';
		}
	}
	return null;
};

LevelGenerator.prototype.IsSimpleCount = function (variable) {
	return variable.Data === 'N' && !variable.Normalization;
};

LevelGenerator.prototype.ExistsColumn = function (column) {
	for (var c = 0; c < this.Dataset.Columns.length; c++) {
		if (this.Dataset.Columns[c].Variable === column.Variable) {
			return true;
		}
	}
	return false;
};

LevelGenerator.prototype.CreateLevel = function (metricVersion) {
	return window.Context.Factory.GetCopyPromise('MetricVersionLevel').then(
		function (data) {
			data.MetricVersion = metricVersion;
			data.Variables = [];
			return(data);
		});
};

LevelGenerator.prototype.CreateVariables = function (newLevel, sourceLevel) {
	// Cuando ubicó el dataset-version-level correcto, copia variables
	// en el newLevel
	for (var v = 0; v < sourceLevel.Variables.length; v++) {
		var cloned = this.CloneVariable(sourceLevel.Variables[v]);
		newLevel.Variables.push(this.MigrateVariable(cloned));
	}
	// Las graba
	return this.Dataset.ScaleGenerator.RegenAndSaveAllLevelVariables(newLevel);
};

LevelGenerator.prototype.CloneVariable = function (variable) {
	var cloned = f.clone(variable);
	cloned.Id = null;
	cloned.Symbology.Id = null;
	for (var n = 0; n < cloned.Values.length; n++) {
		cloned.Values[n].Id = null;
	}
	return cloned;
};

LevelGenerator.prototype.MigrateVariable = function (variable) {
	// Les corrige los columns buscando otras que se llamen igual
	variable.DataColumn = this.MigrateColumn(variable.DataColumn, 'a la formula');
	variable.NormalizationColumn = this.MigrateColumn(variable.NormalizationColumn, 'a la normalización');
	variable.Symbology.CutColumn = this.MigrateColumn(variable.Symbology.CutColumn, 'al criterio de corte');
	variable.Symbology.SequenceColumn = this.MigrateColumn(variable.Symbology.SequenceColumn, 'al criterio de secuencia');
	return variable;
};

LevelGenerator.prototype.MigrateColumn = function (column, text) {
	if (column === null) {
		return null;
	}
	for (var c = 0; c < this.Dataset.Columns.length; c++) {
		var col = this.Dataset.Columns[c];
		if (col.Variable === column.Variable)
			return col;
	}
	this.Messages.push('La variable \'' + column.Variable + '\' correspondiente ' + text + ' del indicador no fue encontrada en el dataset actual.');
	return null;
};

