import axios from 'axios';
import h from '@/map/js/helper';
import Mercator from '@/map/js/Mercator';
import err from '@/common/framework/err';
import c from '@/common/framework/color';
import arr from '@/common/framework/arr';

export default Compare;

function Compare(metric) {
	this.metric = metric;
	this.SelectedVersionIndex = -1;
	this.Active = false;
	if (this.metric.properties.Comparable) {
		this.GenerateComparableValueLabels();
	}
};

Compare.prototype.GenerateComparableValueLabels = function () {
	for (var v = 1; v < this.metric.properties.Versions.length; v++) {
		for (var level of this.metric.properties.Versions[v].Levels) {
			for (var variable of level.Variables) {
				if (variable.Comparable) {
					// Le genera niveles
					var unit = ' pp.';
					var scale = Compare.POINTS_SCALE;
					if (this.UseProportionalDelta(variable)) {
						unit = '%';
						scale = 1;
					}
					variable.ComparableUnit = unit;
					variable.ComparableValueLabels = [];
					var f = function (cut) {
						return Compare.FormatCut(cut * scale);
					};
					this.AddComparableLabel(variable, null, "No disponible");
					this.AddComparableLabel(variable, -50 * scale, "Disminuyó " + f(50) + unit + " o más", -50);
					this.AddComparableLabel(variable, -20 * scale, "↘ " + f(20) + " a " + f(50) + unit, -20);
					this.AddComparableLabel(variable, -10 * scale, "↘ " + f(10) + " a " + f(20) + unit, -10);
					this.AddComparableLabel(variable, -5 * scale, "↘ " + f(5) + " a " + f(10) + unit, -5);
					this.AddComparableLabel(variable, -1 * scale, "↘ " + f(1) + " a " + f(5) + unit, -1);
					this.AddComparableLabel(variable, 1 * scale, "Sin cambios", 1);
					this.AddComparableLabel(variable, 5 * scale, "↗ " + f(1) + " a " + f(5) + unit, 5);
					this.AddComparableLabel(variable, 10 * scale, "↗ " + f(5) + " a " + f(10) + unit, 10);
					this.AddComparableLabel(variable, 20 * scale, "↗ " + f(10) + " a " + f(20) + unit, 20);
					this.AddComparableLabel(variable, 50 * scale, "↗ " + f(20) + " a " + f(50) + unit, 50);
					this.AddComparableLabel(variable, 10000000, "Aumentó " + f(50) + unit + " o más", 10000000);
				}
			}
		}
	}
};

// Una diferencia en puntos porcentuales se escala a la mitad: 25 pp pesan como un 50 % de variación, para que el
// mapa no quede demasiado disperso. Debe coincidir con POINTS_DELTA_SCALE de MergeSnapshotsByDatasetModel.php,
// que es quien asigna la categoría (LID) de cada área.
Compare.POINTS_SCALE = 0.5;

// Con coma decimal (2,5), como se lee en castellano.
Compare.FormatCut = function (cut) {
	return String(cut).replace('.', ',');
};

// colorCut es el corte sin escalar: define el color, que no depende de la unidad.
Compare.prototype.AddComparableLabel = function (variable, cut, caption, colorCut) {
	var color = '';
	if (cut !== null) {
		var maxValue = 60;
		var cutForColor = Math.abs(colorCut);
		if (colorCut > 0) {
			cutForColor += 5;
		}
		if (cutForColor > maxValue) {
			cutForColor = maxValue;
		}
		var extraComponent = (maxValue - cutForColor) / maxValue * 220;  // 240
		var coreComponent = 180 + (maxValue - cutForColor) / maxValue * 55; // 200
		if (colorCut < 0) {
			color = c.MakeColor(extraComponent, extraComponent, coreComponent);
		} else if (colorCut === 1) {
			//color = c.MakeColor(219, 219, 217); uno sucio
			/*color = c.MakeColor(228, 227, 214);
			color = c.MakeColor(230, 229, 216);
			color = c.MakeColor(230, 229, 227);
			color = c.MakeColor(227, 227, 227);
			color = c.MakeColor(235, 235, 235);
			color = c.MakeColor(240, 240, 240);
//			color = c.MakeColor(238, 236, 212); // buen amarillo suave
			color = c.MakeColor(240, 240, 220);
			color = c.MakeColor(240, 240, 230);*/
			color = c.MakeColor(240, 240, 236);
		} else {
			// rojo
			coreComponent = 180 + (maxValue - cutForColor) / maxValue * 75; // 200
			extraComponent = (maxValue - cutForColor) / maxValue * 255;  // 240
			color = c.MakeColor(coreComponent, extraComponent, extraComponent);
		}
	} else {
		color = "#aaa";
	}
	var item = {
		"Id": variable.ComparableValueLabels.length + 1,
		"Name": caption,
		"Value": cut,
		"LineColor": null,
		"FillColor": color,
		"Symbol": null,
		"Visible": true
	};
	variable.ComparableValueLabels.push(item);
};


// En el panel de resumen los aumentos van arriba de «Sin cambios» y las disminuciones abajo, como en el eje de un
// gráfico. «No disponible» (sin corte) conserva su lugar al comienzo.
Compare.prototype.OrderForSummary = function (labels) {
	var unavailable = [];
	var ranges = [];
	for (var label of labels) {
		if (label.Value === null) {
			unavailable.push(label);
		} else {
			ranges.push(label);
		}
	}
	return unavailable.concat(ranges.reverse());
};

Compare.prototype.SelectVersion = function (index) {
	this.SelectedVersionIndex = index;
	this.metric.UpdateSummary();
	this.metric.UpdateMap();
};

Compare.prototype.SelectedVersion = function () {
	// es una válida
	if (this.SelectedVersionIndex !== -1 &&
		this.SelectedVersionIndex < this.metric.properties.Versions.length) {
		return this.metric.properties.Versions[this.SelectedVersionIndex];
	}
	// Si está en -1 o excede el count establece un default
	var maxIndex = this.metric.properties.SelectedVersionIndex - 1;
	if (maxIndex > 0) {
		this.SelectedVersionIndex = maxIndex;
		return this.metric.properties.Versions[this.SelectedVersionIndex];
	}
	if (this.metric.Compare.Active) {
		// la actual es la más baja... la corre
		this.metric.properties.SelectedVersionIndex = 1;
	}
	this.SelectedVersionIndex = 0;
	return this.metric.properties.Versions[this.SelectedVersionIndex];
};

Compare.prototype.UseProportionalDelta = function (variable) {
	var ret = !variable.HasTotals || variable.NormalizationScale !== 100;
	if (variable.IsGap)
		return !ret;
	else
		return ret;
};

Compare.prototype.CalculateCategory = function (variable, delta) {
	for (var category of variable.ComparableValueLabels) {
		if (category.Value !== null &&
			delta <= category.Value) {
			return category.Id;
		}
	};
	return variable.ComparableValueLabels[variable.ComparableValueLabels.length - 1].Id;
};

Compare.prototype.CalculateDelta = function (variable, item, compareItem) {
	var value1 = this.CalculateValue(variable, item);
	var value2 = this.CalculateValue(variable, compareItem);
	if (this.UseProportionalDelta(variable)) {
		if (value2 === 0) {
			return '';
		}
		return (value1 / value2) * 100 - 100;
	} else {
		return value1 - value2;
	}
};

Compare.prototype.CalculateValue = function (variable, item) {
	if (variable.IsGap) {
		return h.calculateValue(h.buildValueTuple(variable, item));
	}
	if (variable.HasTotals) {
		return (item.Total > 0 ? item.Value * variable.NormalizationScale / item.Total : 0);
	} else {
		return item.Value;
	}
};

Compare.prototype.SelectedVariable = function () {
	var variable = this.metric.SelectedVariable();
	if (!variable) {
		return null;
	}
	var variableName = variable.Formula;
	var compareLevel = this.SelectedLevel();
	for (var matchVariable of compareLevel.Variables) {
		if (matchVariable.Formula === variableName) {
			return matchVariable;
		}
	}
	var serie = this.metric.SelectedLevel().Revision;
	throw new Error('No hay valores para esa variable en la serie ' + serie);
};

// Los niveles estándar se emparejan por nombre (provincias, departamentos...); las ubicaciones y
// las zonas propias, por tipo, porque se vinculan por código y no por geografía.
Compare.prototype.LevelsMatch = function (level, otherLevel) {
	if (level.Dataset.Type === 'D') {
		return otherLevel.Dataset.Type === 'D' && otherLevel.ShortName === level.ShortName;
	}
	return otherLevel.Dataset.Type === level.Dataset.Type;
};

Compare.prototype.SelectedLevel = function () {
	var compareVersion = this.SelectedVersion();
	var selectedLevel = this.metric.SelectedLevel();
	for (var level of compareVersion.Levels) {
		if (this.LevelsMatch(selectedLevel, level)) {
			return level;
		}
	}
	var serie = this.metric.SelectedLevel().Revision;
	throw new Error('No hay valores para ese indicador en la serie ' + serie);
};


Compare.prototype.GetVersionsWithComparableVariables = function () {
	// entra en los levels y en las variable, devolviendo pares de { version:, index:}
	var ret = [];
	for (var l = 0; l < this.metric.properties.Versions.length; l++) {
		var version = this.metric.properties.Versions[l];
		if (this.hasComparableVariable(version)) {
			ret.push({ version: version, index: l });
		}
	}
	return ret;
};

Compare.prototype.hasComparableVariable = function (version) {
	var selected = this.metric.SelectedVariable();
	if (selected === null) return false;
	for (var level of version.Levels) {
		for (var variable of level.Variables) {
			if (selected.Formula == variable.Formula) {
				if (variable.Comparable) {
					return true;
				}
			}
		}
	}
	return false;
};

