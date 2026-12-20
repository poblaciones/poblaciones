import axios from 'axios';
import f from '@/backoffice/classes/Formatter';
import axiosClient from '@/common/js/axiosClient';
import arr from '@/common/framework/arr';
import str from '@/common/framework/str';
import ScaleGenerator from './ScaleGenerator';
import LevelGenerator from './LevelGenerator';
import Vue from 'vue';
import promises from '@/common/framework/promises';
import err from '@/common/framework/err';
import session from '@/common/framework/session';


const columnFormatEnum = require("@/common/enums/columnFormatEnum");

export default ActiveDataset;

function ActiveDataset(work, dataset) {
	this.Work = work;
	this.properties = dataset;
	this.GeoreferenceOnce = false;
	this.Labels = null;
	this.Columns = null;
	this.LevelGenerator = new LevelGenerator(this);
	this.ScaleGenerator = new ScaleGenerator(this);
	this.MultilevelMatrix = [];
	this.MetricVersionLevels = [];
	this.GettingColumns = false;
	this.beingDeleted = false;

};

ActiveDataset.prototype.Create = function (workId, caption, successCallback) {
	let url = window.host + '/services/backoffice/CreateDataset';
	this.Work.WorkChanged();
	return axiosClient.getPromise(url, { 'w': workId, 't': caption },
						'crear el dataset');
};

ActiveDataset.prototype.CloneDataset = function (workId, caption) {
	let url = window.host + '/services/backoffice/CloneDataset';
	this.Work.WorkChanged();
	return axiosClient.getPromise(url, { 'w': workId, 'k': this.properties.Id, 'n': caption },
		'duplicar el dataset').then(function (data) {
			window.Db.LoadWorks();
			return data;
		});
};

ActiveDataset.prototype.ConvertCsvLabelsFile = function (workId, data) {
	let url = window.host + '/services/backoffice/ConvertCsvLabelsFile';
	return axiosClient.postPromise(url, { 'w': workId, 'k': this.properties.Id, 'd': data },
		'importar el archivo').then(function (data) {
			return data;
		});
};

ActiveDataset.prototype.ConvertExcelLabelsFile = function (workId, data) {
	let url = window.host + '/services/backoffice/ConvertExcelLabelsFile';
	return axiosClient.postPromise(url, { 'w': workId, 'k': this.properties.Id, 'd': data },
		'importar el archivo').then(function (data) {
			return data;
		});
};

ActiveDataset.prototype.DeleteDataset = function (workId) {
	var loc = this;
	let url = window.host + '/services/backoffice/DeleteDataset';
	this.Work.WorkChanged();
	this.beingDeleted = true;

	return axiosClient.getPromise(url, { 'w': workId, 'k': this.properties.Id },
		'eliminar el dataset').then(function () {
			var datasets = loc.GetMultilevelDatasets();
			if (datasets.length === 1) {
				datasets[0].properties.MultilevelMatrix = null;
			}
			window.Db.LoadWorks();
		}).catch(function () {
			loc.beingDeleted = false;
		});
};


ActiveDataset.prototype.toTwoColumnVariable = function (column) {
	if (column.Id === null || column.Id === -100 || column.Id === 0) {
		return { Info: null, Column: null };
	}
	if (column.Id > 0) {
		return { Info: 'O', Column: column };
	}
	var specials = this.GetRichColumns();
	for (let i = 0; i < specials.length; i++) {
		if (specials[i].Id === column.Id) {
			return { Info: specials[i].Code, Column: null };
		}
	}
	throw new Error('Columna no reconocida.');
};

ActiveDataset.prototype.fromTwoColumnVariable = function (columnInfo, columnRef) {
	if (columnInfo === null) {
		return this.GetNullColumn()[0];
	}
	if (columnInfo === 'O') {
		return columnRef;
	}
	var specials = this.GetRichColumns();
	for (let i = 0; i < specials.length; i++) {
		if (specials[i].Code === columnInfo) {
			return specials[i];
		}
	}
	throw new Error('La columna no pudo ser reconocida.');
};

ActiveDataset.prototype.formatNormalizationScale = function(scale) {
	var scales = this.GetNormalizationScales();
	for (let i = 0; i < scales.length; i++) {
		if (scales[i].Id === scale) {
			return scales[i].Caption;
		}
	}
	throw new Error('La escala de normalización no pudo ser reconocida.');
};

ActiveDataset.prototype.formatTwoColumnVariable = function(columnInfo, columnRef, varnameOnly) {
	var column = this.fromTwoColumnVariable(columnInfo, columnRef);
	if (column === null) {
		return '-';
	} else {
		return f.formatColumn(column, varnameOnly);
	}
};

ActiveDataset.prototype.formatTwoColumnVariableTooltip = function(columnInfo, columnRef) {
	var column = this.fromTwoColumnVariable(columnInfo, columnRef);
	if (column === null) {
		return '';
	} else {
		return f.formatColumnTooltip(column);
	}
};

ActiveDataset.prototype.MoveVariableUp = function (level, variable) {
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/MoveVariableUp',
		{ 'v': variable.Id, 'k': this.properties.Id }, 'cambiar la ubicación de la variable')
		.then(function (data) {
			arr.MoveUp(level.Variables, variable);
		});
};

ActiveDataset.prototype.MoveVariableDown = function (level, variable) {
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/MoveVariableDown',
		{ 'v': variable.Id, 'k': this.properties.Id }, 'cambiar la ubicación de la variable')
		.then(function (data) {
			arr.MoveDown(level.Variables, variable);
		});
};

ActiveDataset.prototype.GetColumnById = function (id) {
	for(let i = 0; i < this.Columns.length; i++) {
		let col = this.Columns[i];
		if (col.Id + '' === id + '') {
			return col;
		}
	}
	throw new Error('Columna no encontrada.');
};


ActiveDataset.prototype.UpdateRowValues = function (selectedId, setValues) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateRowValues',
		{ 'k': this.properties.Id, 'id': selectedId, 'v': setValues }, 'actualizar la fila del dataset'
		).then(function(data) {
			loc.ScaleGenerator.Clear();
			return data;
		});
};

ActiveDataset.prototype.Update = function () {
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateDataset',
			{ 'd': this.properties }, 'actualizar los atributos del dataset');
};

ActiveDataset.prototype.UpdateRegen = function () {
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateDatasetRegenData',
			{ 'd': this.properties }, 'actualizar los atributos del dataset');
};

ActiveDataset.prototype.DeleteMetricVersionLevel = function (level) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/DeleteMetricVersionLevel',
		{ 'k': loc.properties.Id, 'l': level.Id }, 'eliminar el indicador').then(function () {
			arr.RemoveById(loc.MetricVersionLevels, level.Id);
			window.Db.LoadWorks();
			window.Context.RefreshMetrics();
			loc.Work.MetricVersions.Refresh();
		});
};

ActiveDataset.prototype.DeleteVariable = function (level, variable) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/DeleteVariable',
		{ 'k': loc.properties.Id, 'l': level.Id, 'v': variable.Id }, 'quitar la variable').then(function () {
			arr.RemoveById(level.Variables, variable.Id);
		});
};
ActiveDataset.prototype.ResolveVariableCaption = function (variable) {
	var column = this.fromTwoColumnVariable(variable.Data, variable.DataColumn);
	var columnText = '';
	if (variable.IsGap)
	{
		var gapColumn = this.fromTwoColumnVariable(variable.GapData, variable.GapDataColumn);
		columnText = "Brecha de '";
		if (variable.Data !== 'N') {
			columnText += f.formatColumnText(column);
		} else {
			columnText += 'Conteo';
		}
		columnText += "' con respecto a '";
		if (variable.GapData !== 'N') {
			columnText += f.formatColumnText(gapColumn);
		} else {
			columnText += 'Conteo';
		}
		columnText += "'";
	}
	else
	{
		if (variable.DataColumnIsCategorical) {
			columnText = 'Conteo';
		} else if (variable.Data !== 'N') {
			columnText = f.formatColumnText(column);
		} else {
			columnText = 'Conteo';
		}
	}
	// Agrega criterio de corte tal como se va a ver en el frontend público
	if (variable.Symbology.CutMode === 'V' && variable.Symbology.CutColumn !== null) {
		var byText = f.formatColumnText(variable.Symbology.CutColumn);
		if (columnText.length === 0) {
			columnText = 'Por ' + byText;
		} else {
			columnText += ' por ' + byText;
		}
	}
	if (variable.FilterValue !== null) {
		columnText += ' (' + this.formatFilter(variable) + ')';
	}
	return columnText;
};

ActiveDataset.prototype.UpdateVariable = function (level, variable) {
	var levelNoVariables = f.clone(level);
	levelNoVariables.Variables = null;
	// Establece caption
	variable.Caption = this.ResolveVariableCaption(variable);
	// graba
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateVariable',
		{ 'k': this.properties.Id, 'l': levelNoVariables, 'v': variable }, 'actualizar la variable').then(
		function (data) {
			if (variable.Id === null || variable.Id === 0) {
				if (level.Variables.indexOf(variable) === -1) {
					level.Variables.push(variable);
				}
				variable.Id = data.VariableId;
				variable.Order = data.Order;
			} else {
				// la busca y reemplaza
				for (var n = 0; n < level.Variables.length; n++) {
					if (level.Variables[n].Id === variable.Id) {
						Vue.set(level.Variables, n, variable);
						break;
					}
				}
			}
			if (variable.IsDefault) {
				for (var n = 0; n < level.Variables.length; n++) {
					if (level.Variables[n].Id !== variable.Id) {
						level.Variables[n].IsDefault = false;
					}
				}
			}
			return data;
		});
};
ActiveDataset.prototype.makeFilter = function (variable, operator, value) {
	var ret = variable.Variable + "\t" + operator + "\t";
	if (operator !== "IS NULL" && operator !== "IS NOT NULL") {
		ret += value;
	}
	return ret;
};

ActiveDataset.prototype.parseFilter = function (variable) {
	var parts = variable.FilterValue.split("\t");
	var operator = parts[1];
	var isUnary = false;
	var formattedOperator = ' ' + operator + ' ';

	if (operator == '<>') {
		formattedOperator = ' ≠ ';
	} else if (operator == 'LIKE') {
		formattedOperator = ' contiene ';
	} else if (operator == 'NOT LIKE') {
		formattedOperator = ' no contiene ';
	} else if (operator == 'IS NULL' || operator == 'IS NOT NULL') {
		if (operator == 'IS NULL') {
			formattedOperator = ' = nulo o vacío';
			isUnary = true;
		}
		if (operator == 'IS NOT NULL') {
			formattedOperator = ' <> nulo o vacío';
			isUnary = true;
		}
	}
	var value = parts[2];
	var formattedValue = value;
	if (value && value.length > 1 && (value.startsWith('"') || value.startsWith("'"))) {
		formattedValue = value.substring(1, value.length - 1);
	}

	return {
		Column: this.GetColumnFromVariable(parts[0], false),
		Operator: operator,
		FormattedOperator: formattedOperator,
		Value: value,
		FormattedValue: formattedValue,
		IsUnary: isUnary
	};
};

ActiveDataset.prototype.formatFilter = function (variable) {
	var filter = this.parseFilter(variable);
	var ret = filter.Column.Caption + filter.FormattedOperator;
	if (!filter.IsUnary) {
		ret += filter.FormattedValue;
	}
	return ret;
};

ActiveDataset.prototype.CalculateNewMetricUrl = function (type) {
	return window.host + '/services/backoffice/CalculateNew' + str.Capitalize(type) + 'Metric';
};

ActiveDataset.prototype.StepCalculateNewMetricUrl = function (type) {
	return window.host + '/services/backoffice/StepCalculateNew' + str.Capitalize(type) + 'Metric';
};

ActiveDataset.prototype.CalculatedMetricExists = function (variableId) {
	return axios.get(window.host + '/services/backoffice/CalculatedMetricExists', session.AddSession(window.host, {
		params: { k: this.properties.Id, v: variableId }
	})).then(function (res) {
		session.ReceiveSession(window.host, res);
		return res.data.columnExists;
	}).catch(function (error) {
		err.err('CalculatedMetricExists', error);
	});
};

ActiveDataset.prototype.CreateMetricVersionLevel = function (level) {
	var loc = this;
	var levelNoVariables = f.clone(level);
	levelNoVariables.Variables = null;
	this.Work.WorkChanged();

	return axiosClient.postPromise(window.host + '/services/backoffice/CreateMetricVersionLevel',
		{ 'k': this.properties.Id, 'l': levelNoVariables }, 'actualizar el indicador').then(
			function (data) {
				return loc.receiveUpdatedLevel(data, level);
			});
};

ActiveDataset.prototype.UpdateMetricVersionLevel = function (level) {
	var loc = this;
	var levelNoVariables = f.clone(level);
	levelNoVariables.Variables = null;
	this.Work.WorkChanged();

	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateMetricVersionLevel',
		{ 'k': this.properties.Id, 'l': levelNoVariables }, 'actualizar el indicador').then(
			function (data) {
				return loc.receiveUpdatedLevel(data, level);
			});
};

ActiveDataset.prototype.receiveUpdatedLevel = function (data, level) {
	var isNew = (level.Id === 0 || level.Id === null);
	level.Id = data.LevelId;
	level.MetricVersion.Id = data.MetricVersionId;
	level.MetricVersion.Metric.Id = data.MetricId;
	if (data.Variables && data.Variables.length > 0) {
		arr.AddRange(level.Variables, data.Variables);
	}
	if (isNew) {
		this.MetricVersionLevels.push(level);
		window.Db.LoadWorks();
	} else {
		arr.ReplaceById(this.MetricVersionLevels, level.Id, level);
	}
	window.Context.RefreshMetrics();
	this.Work.MetricVersions.Refresh();
	return data;
};

ActiveDataset.prototype.GetMultilevelDatasets = function () {
	var ret = [];
	for(var n = 0; n < this.Work.Datasets.length; n++)
	{
		var ds = this.Work.Datasets[n];
		if (ds.properties.Id !== this.properties.Id &&
			ds.properties.MultilevelMatrix === this.properties.MultilevelMatrix &&
			ds.properties.MultilevelMatrix !== null) {
				ret.push(ds);
		}
	}
	return ret;
};

ActiveDataset.prototype.UpdateMultilevelMatrix = function (id1, matrix1, id2, matrix2) {
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/UpdateMultilevelMatrix',
		{ 'd1': id1, 'm1': (matrix1 ? matrix1 : 0), 'd2': id2, 'm2': (matrix2 ? matrix2 : 0) }, 'guardar la relación multinivel');
};

ActiveDataset.prototype.AcquireMultilevelMatrix = function () {
	var max = 1;
	for(var n = 0; n < this.Work.Datasets.length; n++)
	{
		var ds = this.Work.Datasets[n];
		if (ds.properties.Id !== this.properties.Id &&
			ds.properties.MultilevelMatrix !== null &&
			parseInt(ds.properties.MultilevelMatrix) >= max) {
				max = parseInt(ds.properties.MultilevelMatrix) + 1;
		}
	}
	this.properties.MultilevelMatrix = max;
};

ActiveDataset.prototype.AutoRecodeValues = function (column, list, newName, newLabel) {
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/AutoRecodeValues',
			{ 'i': list, 'c': column.Id, 'l': newLabel, 'n': newName }, 'recodificar los valores');
};

ActiveDataset.prototype.CalculateColumn = function (column, operationKey, operands) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateColumnValues',
		{ 'k': this.properties.Id, 'c': column.Id, 'o': operationKey, 'a': operands }, 'calcular los valores de la columna'
	).then(function (data) {
		loc.ScaleGenerator.Clear();
		return data;
	});
};

ActiveDataset.prototype.UpdateLabels = function (column, list, deletedList) {
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateLabels',
			{ 'i': list, 'c': column.Id, 'd': deletedList }, 'actualizar las etiquetas');
};

ActiveDataset.prototype.GetDataUrl = function () {
	return window.host + '/services/backoffice/GetDatasetDataPaged?k=' + this.properties.Id;
};
ActiveDataset.prototype.GetErrorsUrl = function () {
	return window.host + '/services/backoffice/GetDatasetErrors?k=' + this.properties.Id;
};


ActiveDataset.prototype.GetMultiGeoreferenceByLatLongUrl = function () {
	return window.host + '/services/backoffice/CreateMultiGeoreferenceByLatLong';
};

ActiveDataset.prototype.GetMultiGeoreferenceByCodesUrl = function () {
	return window.host + '/services/backoffice/CreateMultiGeoreferenceByCodes';
};

ActiveDataset.prototype.GetStartSummarizeUrl = function () {
	return window.host + '/services/backoffice/StartSummarize';
};

ActiveDataset.prototype.GetStepSummarizeUrl = function () {
	return window.host + '/services/backoffice/StepSummarize';
};

ActiveDataset.prototype.AddSummarizeIndicators = function (quantityColumnId, addDefaultCount, quantityCaption, sourceDatasetId) {
	this.Work.WorkChanged();
	var flag = '0';
	if (addDefaultCount) {
		flag = '1';
	}
	return axiosClient.getPromise(window.host + '/services/backoffice/AddSummarizeIndicators',
		{ k: this.properties.Id, q: quantityColumnId, d: flag, n: quantityCaption, s: sourceDatasetId }, 'crear los indicadores del dataset sumarizado');
};

ActiveDataset.prototype.GetMultiGeoreferenceByShapesUrl = function () {
	return window.host + '/services/backoffice/CreateMultiGeoreferenceByShapes';
};

ActiveDataset.prototype.GetStepMultiGeoreferenceUrl = function () {
	return window.host + '/services/backoffice/StepMultiGeoreference';
};

ActiveDataset.prototype.Selected = function () {
	if (this.GettingColumns === false) {
		this.CalculateMultilevelMatrix();
		return this.EnsureColumnsAndExec();
	} else
		return null;
};


ActiveDataset.prototype.CalculateMultilevelMatrix = function () {
	var ret = [];
	for (var n = 0; n < this.Work.Datasets.length; n++) {
		var ds = this.Work.Datasets[n];
		if (ds !== this) {
			ret.push({
				ds: ds, Id: ds.properties.Id, Caption: ds.properties.Caption,
				Bounded: ds.properties.MultilevelMatrix === this.properties.MultilevelMatrix &&
				ds.properties.MultilevelMatrix !== null
			});
		}
	}
	this.MultilevelMatrix = ret;
};

ActiveDataset.prototype.ReloadProperties = function () {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/GetDataset',
		{ 'k': this.properties.Id }, 'obtener los atributos del dataset').then(function (data) {
			loc.properties = data;
		});
};


ActiveDataset.prototype.ReloadColumns = function () {
	this.Columns = null;
	return this.EnsureColumnsAndExec();
};

ActiveDataset.prototype.GetLabelFromVariable = function (varName) {
	if (this.Columns === null) {
		return '';
	}
	for (var n = 0; n < this.Columns.length; n++) {
		if (this.Columns[n].Variable === varName) {
			return this.Columns[n].Caption;
		}
	}
	return '[ND]';
};

ActiveDataset.prototype.GetNewUniqueVariableName = function (varName) {
	if (this.GetColumnFromVariable(varName, false) === null)
		return varName;
	var i = 1;
	while (this.GetColumnFromVariable(varName + "_" + i, false) !== null) {
		i++;
	}
	return varName + "_" + i;
};

ActiveDataset.prototype.GetColumnFromVariable = function (varName, throwError = true) {
	for (var n = 0; n < this.Columns.length; n++) {
		if (this.Columns[n].Variable === varName) {
			return this.Columns[n];
		}
	}
	if (throwError) {
		throw new Error('Columna no encontrada.');
	} else {
		return null;
	}
};

ActiveDataset.prototype.DeleteColumns = function (columnIds) {
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/DeleteDatasetColumns',
			{ 'k': this.properties.Id, 'ids': columnIds }, 'eliminar la(s) variable(s)');
};

ActiveDataset.prototype.SetColumnOrder = function (idsArray,
						successCallback, errorCallback) {
	this.Work.WorkChanged();
	var loc = this;
	var CancelToken = axios.CancelToken;
	var retCancel = null;
	axios.get(window.host + '/services/backoffice/SetColumnOrder', session.AddSession(window.host, {
		params: {
				'k': this.properties.Id,
				'cols': idsArray
			},
			cancelToken: new CancelToken(function executor(c) { retCancel = c; })
	})).then(function (res) {
		session.ReceiveSession(window.host, res);
		successCallback();
	}).catch(function (error) {
		errorCallback(error.message);
		err.errDialog('SetColumnOrder', 'actualizar la posición de la variable', error);
		});
	return retCancel;
};

ActiveDataset.prototype.SaveColumn = function (variable) {
	this.Work.WorkChanged();

	return axiosClient.postPromise(window.host + '/services/backoffice/SaveColumn',
		{ 'k': this.properties.Id, 'c': variable },
		'actualizar los atributos de la variable');
};

ActiveDataset.prototype.SkipAllRows = function () {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/OmmitDatasetAllRows',
		{ 'k': this.properties.Id },  'marcar las filas como omitidas'
	).then(function(data) {
		loc.ScaleGenerator.Clear();
		return data;
	});
};

ActiveDataset.prototype.SkipRows = function (rowIds) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/OmmitDatasetRows',
		{ 'k': this.properties.Id, 'ids': rowIds },  'marcar las filas como omitidas'
	).then(function(data) {
		loc.ScaleGenerator.Clear();
		return data;
	});
};

ActiveDataset.prototype.CreateRow = function () {
	this.Work.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/CreateDatasetRow',
			{	'k': this.properties.Id }, 'crear una nueva fila'
	).then(function(data) {
		return data.Id;
	});
};


ActiveDataset.prototype.DeleteRows = function (rowIds) {
	var loc = this;
	this.Work.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/DeleteDatasetRows',
			{	'k': this.properties.Id, 'ids': rowIds }, 'eliminar las filas seleccionadas'
	).then(function(data) {
		loc.ScaleGenerator.Clear();
		return data;
	});
};

ActiveDataset.prototype.ValidAlignments = function () {
	return [{ Id: 0, Caption: 'Izquierda' },
					{ Id: 1, Caption: 'Derecha' },
					{ Id: 2, Caption: 'Centrado' }];
};

ActiveDataset.prototype.ValidMeasures = function () {
	return [{ Id: 1, Caption: 'Nominal' },
					{ Id: 2, Caption: 'Ordinal' },
					{ Id: 3, Caption: 'Continua' }];
};

ActiveDataset.prototype.ValidMeasuresString = function () {
	return [ { Id: 1, Caption: 'Nominal' },
					{ Id: 2, Caption: 'Ordinal' }];
};

ActiveDataset.prototype.ValidFormats = function () {
	return [{ Id: 1, Caption: 'Texto' },
					{ Id: 5, Caption: 'Numérico' }];
};

ActiveDataset.prototype.EnsureColumnsAndExec = function () {
	if (this.Columns !== null && this.Labels !== null) {
		return promises.ReadyPromise();
	}
	this.Columns = null;
	this.Labels = null;
	this.MetricVersionLevels = null;
	this.GettingColumns = true;
	var loc = this;

	// Consulta en paralelo las columnas, las etiquetas y los indicadores para recargarlos
	var getColumns = axiosClient.getPromise(window.host + '/services/backoffice/GetDatasetColumns',
		{ 'k': this.properties.Id }, 'Obtener las variables del dataset');
	var getColumnLabels = axiosClient.getPromise(window.host + '/services/backoffice/GetDatasetColumnsLabels',
		{ 'k': this.properties.Id }, 'Obtener las etiquetas de las variables');
	var getLevels = this.LoadMetricVersionLevels();
	return Promise.all([getColumns, getColumnLabels, getLevels]).then(function (values) {
		loc.Columns = values[0];
		loc.Labels = values[1];
	}).finally(function () {
		loc.GettingColumns = false;
	});
};


ActiveDataset.prototype.GetRelatedDatasets = function () {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/GetRelatedDatasets',
		{ 'k': this.properties.Id }, 'obtener los datasets relacionados').then(function (res) {
			return res;
		});
};

ActiveDataset.prototype.LevelMetrics = function (sourceDatasetId) {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/LevelDatasetMetrics',
		{ 'sk': sourceDatasetId, 'tk': this.properties.Id }, 'nivelar los indicadores del dataset').then(function (res) {
			return loc.LoadMetricVersionLevels();
		});
};

ActiveDataset.prototype.LoadMetricVersionLevels = function () {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/GetDatasetMetricVersionLevels',
		{ 'k': this.properties.Id }, 'obtener los indicadores del dataset').then(function (res) {
			loc.MetricVersionLevels = res;
			return res;
		});
};

ActiveDataset.prototype.GetNumericTextAndRichColumns = function (includeNull) {
	var ret = [];
	if (includeNull) {
		ret = ret.concat(this.GetNullColumn());
	}
	if (this.Columns) {
		ret = ret.concat(this.GetSeparator('Variables del dataset'));
		ret = ret.concat(this.Columns);
	}
	ret = ret.concat(this.GetSeparator('Otras variables'));
	ret = ret.concat(this.GetRichColumns());
	return ret;
};

ActiveDataset.prototype.GetNumericAndTextColumns = function (includeNull) {
	var ret = [];
	if (includeNull) {
		ret = ret.concat(this.GetNullColumn());
	}
	ret = ret.concat(this.GetSeparator('Variables numéricas'));
	ret = ret.concat(this.GetNumericColumns());
	ret = ret.concat(this.GetSeparator('Otras variables', -1000));
	ret = ret.concat(this.GetTextColumns());
	return ret;
};

ActiveDataset.prototype.GetNumericAndRichColumns = function (includeNull) {
	var ret = [];
	if (includeNull) {
		ret = ret.concat(this.GetNullColumn());
	}
	ret = ret.concat(this.GetSeparator('Variables del dataset'));
	ret = ret.concat(this.GetNumericColumns());
	ret = ret.concat(this.GetSeparator('Otras variables'));
	ret = ret.concat(this.GetRichColumns());
	return ret;
};

ActiveDataset.prototype.GetNormalizationScales = function () {
	var scales = [{	Id: 100, Caption: 'Porcentaje' },
									{	Id: 1, Caption: 'n cada unidad' },
									{	Id: 1000, Caption: 'n cada mil' },
									{	Id: 10000, Caption: 'n cada 10 mil' },
									{ Id: 100000, Caption: 'n cada 100 mil' },
									{ Id: 1000000, Caption: 'n cada 1 millón' }];
	return scales;
};

ActiveDataset.prototype.GetNullColumn = function () {
	return [{ Id: 0, Caption: '[Ninguna]', Code: null }];
};

ActiveDataset.prototype.GetSeparator = function (label, id = -100) {
	return [{ Id: id, Caption: label, Code: 'O', Separator: true }];
};
ActiveDataset.prototype.GetRichColumns = function () {
	if (this.properties.Type == 'L') {
		return [ { Id: -10, Caption: 'Conteo', Code: 'N' }];
	} else {
		return [
			{ Id: -10, Caption: 'Conteo', Code: 'N' },
			{ Id: -1, Caption: 'Población total', Code: 'P' },
			{ Id: -2, Caption: 'Hogares', Code: 'H' },
			{ Id: -3, Caption: 'Adultos (>=18)', Code: 'A' },
			{ Id: -4, Caption: 'Niños (<18)', Code: 'C' },
			{ Id: -5, Caption: 'Área m²', Code: 'M' },
			{ Id: -6, Caption: 'Área km²', Code: 'K' }];
	}
};


ActiveDataset.prototype.ColumnHasLabels = function (column) {
	if (!this.Labels) {
		return false;
	}
	var labels = this.Labels[column.Id];
	if (!labels)
		return false;
	else
		return (labels.length > 0);
};

ActiveDataset.prototype.GetColumnsForSequenceColumn = function () {
	return this.GetNumericColumns();
};

ActiveDataset.prototype.GetColumnsForCutColumn = function () {
	var ret = this.GetNumericWithLabelColumns();
	return ret.concat(this.GetTextColumns());
};

ActiveDataset.prototype.GetNumericWithLabelColumns = function () {
	if (this.Columns === null) {
		return [];
	}
	var columns = [];
	for (let i = 0; i < this.Columns.length; i++) {
		if (this.Columns[i].Format === columnFormatEnum.NUMBER) {
			var labels = this.Labels[this.Columns[i].Id];
			if (labels && labels.length > 0) {
				columns.push(this.Columns[i]);
			}
		}
	}
	return columns;
};

ActiveDataset.prototype.GetTextColumns = function () {
	if (this.Columns === null) {
		return [];
	}
	var columns = [];
	for (let i = 0; i < this.Columns.length; i++) {
		if (this.Columns[i].Format === columnFormatEnum.STRING) {
			columns.push(this.Columns[i]);
		}
	}
	return columns;
};

ActiveDataset.prototype.GetNumericColumns = function () {
	if (this.Columns === null) {
		return [];
	}
	var columns = [];
	for (let i = 0; i < this.Columns.length; i++) {
		if (this.Columns[i].Format === columnFormatEnum.NUMBER) {
			columns.push(this.Columns[i]);
		}
	}
	return columns;
};

ActiveDataset.prototype.GetDistinctColumnValues = function (columnId) {
	return axiosClient.getPromise(window.host + '/services/backoffice/GetColumnUniqueValues',
			{ 'k': this.properties.Id, 'c': columnId }, 'obtener los valores para la columna');
};


ActiveDataset.prototype.GetColumnsForJqxGrid = function (showingErrors, validate) {
	if (this.Columns === null) {
		return [];
	}
	var columns = [];
	var newColumn = {};

	if (showingErrors === true) {
		newColumn = {};
		newColumn.text = 'Problema';
		newColumn.datafield = 'internal__Err';
		newColumn.width = 320;
		newColumn.cellsrenderer = this.cellsRenderer;
		newColumn.pinned = true;
		columns.push(newColumn);
	}
	for (let i = 0; i < this.Columns.length; i++) {
		let datasetColumn = this.Columns[i];
		newColumn = {};
		newColumn.text = datasetColumn.Variable;
		newColumn.datafield = datasetColumn.Variable;
		if (this.Labels && this.Labels[datasetColumn.Id]) {
			let currentLabels = this.Labels[datasetColumn.Id];
			newColumn.filtertype = 'list';
			newColumn.filteritems = this.getLabelList(currentLabels);
		}
		if (datasetColumn.Format === columnFormatEnum.NUMBER) {
			newColumn.cellsformat = 'd' + datasetColumn.Decimals;
		}
		newColumn.cellsalign = this.spssAlignmentToGridAligment(datasetColumn.Alignment);
		newColumn.align = 'center';
		var size = (datasetColumn.ColumnWidth < 30 ? datasetColumn.ColumnWidth * 10 : 200);
		newColumn.width = (size < 100 ? 100 : size) + 'px';
		newColumn.cellsrenderer = this.cellsRenderer;
		if (validate) {
			newColumn.editable = true;
			newColumn.validation = validate;
		}
		this.setRenderer(newColumn);

		columns.push(newColumn);
	}
	return columns;
};

ActiveDataset.prototype.setRenderer = function(col) {
	var loc = this;
	col.rendered = function (ele, alignment, height) {
		var tooltip = loc.GetLabelFromVariable(col.text);
		if (tooltip == null || tooltip.trim() == '') {
			tooltip = col.text;
		} else {
			if (tooltip != col.text) {
				tooltip = col.text + " - " + tooltip;
			}
		}
		ele.html('<span style="cursor: default;" title="' + str.EscapeHtml(tooltip) + '">' + str.EscapeHtml(col.text) + '</span>');
	};
};

ActiveDataset.prototype.cellsRenderer = function (row, columnfield, value, defaulthtml, columnproperties) {
	var text = '' + str.EscapeHtml(value);
	if (columnproperties.cellsformat && columnproperties.cellsformat[0] == 'd' && text !== '') {
		var decimals = parseInt(columnproperties.cellsformat.substring(1));
		text = value.toFixed(decimals);
		text = text.replace('.', ',');
	}
	return '<div class="gridCell" style="overflow: hidden !important;text-align:' + columnproperties.cellsalign + '">' + text + '</div>';
};

ActiveDataset.prototype.getLabelList = function (list) {
	var ret = [];
	for (var n = 0; n < list.length; n++) {
		ret.push({ label: list[n].Value + '. ' + list[n].Caption, value: list[n].Value });
	}
	return ret;
};

ActiveDataset.prototype.spssAlignmentToGridAligment = function (align) {
	switch (align) {
		case 0:
			return 'left';
		case 2:
			return 'center';
		case 1:
			return 'right';
		default:
			return 'center';
	}
};

ActiveDataset.prototype.GetDataFieldByColumnId = function (showingErrors, columnId) {
	var column = this.GetColumnById(columnId);
	var dataFields = this.GetDataFieldsForJqxGrid(showingErrors);
	for (let i = 0; i < dataFields.length; i++) {
		let dataField = dataFields[i];
		if (dataField.name === column.Variable) {
			return dataField;
		}
	}
	throw new Error('DataField no encontrado.');
};

ActiveDataset.prototype.GetDataFieldsForJqxGrid = function (showingErrors) {
	var datafields = [];

	if (this.Columns !== null) {
		if (showingErrors) {
			datafields.push({ name: 'internal__Err', type: 'string', map: '0' });
		}
		for (let i = 0; i < this.Columns.length; i++) {
			let column = this.Columns[i];
			let datafield = {};
			datafield.name = column.Variable;
			datafield.map = '' + datafields.length;
			if (column.Format === columnFormatEnum.NUMBER) {
				datafield.type = 'number';
			} else {
				datafield.type = 'string';
			}
			datafields.push(datafield);
		} // fin del for
		datafields.push({ name: 'internal__Id', type: 'number', map: '' + datafields.length });
	}
	return datafields;
};
