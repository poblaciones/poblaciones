import GeographyOrder from '@/backoffice/classes/GeographyOrder';

export default SummarizeRules;

const STEP_GEOREFERENCE_ATTRIBUTES = 5;
const STEP_GEOREFERENCE_COMPLETED = 6;
const COORDINATE_ATTRIBUTES = ['startLatColumnId', 'startLonColumnId', 'endLatColumnId', 'endLonColumnId'];

function SummarizeRules() {
};

SummarizeRules.FindGeography = function (geographies, geographyId) {
	if (geographyId === null || geographyId === undefined) {
		return null;
	}
	for (var n = 0; n < geographies.length; n++) {
		if (geographies[n].Id === geographyId) {
			return geographies[n];
		}
	}
	return null;
};

// La jerarquía se toma del catálogo: la geografía que trae el dataset puede no incluir ParentId.
SummarizeRules.ResolveDatasetGeography = function (dataset, geographies) {
	var geography = dataset.properties.Geography;
	var fromCatalog = SummarizeRules.FindGeography(geographies, geography.Id);
	if (fromCatalog !== null) {
		return fromCatalog;
	}
	return geography;
};

SummarizeRules.IsByCodes = function (dataset) {
	return dataset.properties.Type === 'D' && !!dataset.properties.Geography;
};

// Niveles superiores de una geografía, del más cercano al más lejano.
SummarizeRules.GetUpperLevels = function (geography, geographies) {
	var ret = [];
	var current = SummarizeRules.FindGeography(geographies, geography.ParentId);
	while (current !== null) {
		ret.push(current);
		current = SummarizeRules.FindGeography(geographies, current.ParentId);
	}
	return ret;
};

// El dataset debe estar georreferenciado. Si lo está por códigos, necesita algún nivel superior.
SummarizeRules.CanSummarize = function (dataset, geographies) {
	var properties = dataset.properties;
	if (!properties.Table || properties.Geocoded !== true) {
		return false;
	}
	if (!SummarizeRules.IsByCodes(dataset)) {
		return true;
	}
	return SummarizeRules.GetUpperLevels(SummarizeRules.ResolveDatasetGeography(dataset, geographies), geographies).length > 0;
};

// Por códigos solo tienen sentido los niveles superiores de la misma jerarquía;
// con puntos o zonas la pertenencia se resuelve por ubicación y sirve cualquier geografía.
SummarizeRules.GetCandidateGeographies = function (dataset, geographies) {
	if (SummarizeRules.IsByCodes(dataset)) {
		return SummarizeRules.GetUpperLevels(SummarizeRules.ResolveDatasetGeography(dataset, geographies), geographies);
	}
	return SummarizeRules.SortGeographies(geographies);
};

// Solo se propone una geografía cuando la jerarquía lo determina: el nivel inmediato superior.
SummarizeRules.DefaultGeographyId = function (dataset, geographies) {
	if (!SummarizeRules.IsByCodes(dataset)) {
		return null;
	}
	var upper = SummarizeRules.GetUpperLevels(SummarizeRules.ResolveDatasetGeography(dataset, geographies), geographies);
	if (upper.length === 0) {
		return null;
	}
	return upper[0].Id;
};

// Mismo orden que el combo de georreferenciación por códigos.
SummarizeRules.SortGeographies = function (geographies) {
	return GeographyOrder.SortCopies(geographies);
};

// Variables con las que se georreferenció por ubicación: sumarlas no tiene sentido.
SummarizeRules.GetCoordinateColumnIds = function (dataset) {
	var ret = [];
	if (!dataset.properties.GeoreferenceAttributes) {
		return ret;
	}
	var attributes = JSON.parse(dataset.properties.GeoreferenceAttributes);
	for (var n = 0; n < COORDINATE_ATTRIBUTES.length; n++) {
		var id = attributes[COORDINATE_ATTRIBUTES[n]];
		if (id !== undefined && id !== null) {
			ret.push(parseInt(id));
		}
	}
	return ret;
};

SummarizeRules.GetSumColumns = function (numericColumns, excludedColumnIds) {
	var ret = [];
	for (var n = 0; n < numericColumns.length; n++) {
		if (!excludedColumnIds.includes(parseInt(numericColumns[n].Id))) {
			ret.push(numericColumns[n]);
		}
	}
	return ret;
};

SummarizeRules.IsGeoreferenceSuccessful = function (step) {
	return step === STEP_GEOREFERENCE_ATTRIBUTES || step === STEP_GEOREFERENCE_COMPLETED;
};
