export default ImportGuide;

// Formatos que admite la importación de elementos y los textos de ayuda del popup. El primero es el que se sugiere.
function ImportGuide() {
}

ImportGuide.GEOJSON = 'geojson';
ImportGuide.KML = 'kml';
ImportGuide.CSV = 'csv';

const CSV_EXAMPLE = 'titulo,comentario,lat,lon\n'
	+ 'Escuela 12,Sin acceso para sillas de ruedas,-34.6037,-58.3816\n'
	+ 'Escuela 31,Rampa en construcción,-34.6118,-58.4173\n';

const GEOJSON_GEOMETRIES = {
	MARKER: { type: 'Point', coordinates: [-58.3816, -34.6037] },
	COMMENT: { type: 'Point', coordinates: [-58.3816, -34.6037] },
	LINE: { type: 'LineString', coordinates: [[-58.40, -34.60], [-58.41, -34.61]] },
	POLYGON: { type: 'Polygon', coordinates: [[[-58.40, -34.60], [-58.39, -34.60], [-58.39, -34.59], [-58.40, -34.60]]] }
};

const KML_GEOMETRIES = {
	MARKER: '<Point><coordinates>-58.3816,-34.6037</coordinates></Point>',
	COMMENT: '<Point><coordinates>-58.3816,-34.6037</coordinates></Point>',
	LINE: '<LineString><coordinates>-58.40,-34.60 -58.41,-34.61</coordinates></LineString>',
	POLYGON: '<Polygon><outerBoundaryIs><LinearRing><coordinates>-58.40,-34.60 -58.39,-34.60 -58.39,-34.59 -58.40,-34.60</coordinates></LinearRing></outerBoundaryIs></Polygon>'
};

function geoJsonExample(listType) {
	return JSON.stringify({
		type: 'FeatureCollection',
		features: [
			{ type: 'Feature', properties: { title: 'Escuela 12', description: 'Sin acceso para sillas de ruedas' }, geometry: GEOJSON_GEOMETRIES[listType] }
		]
	}, null, 2);
}

function kmlExample(listType) {
	return '<?xml version="1.0" encoding="UTF-8"?>\n'
		+ '<kml xmlns="http://www.opengis.net/kml/2.2">\n'
		+ '  <Document>\n'
		+ '    <Placemark>\n'
		+ '      <name>Escuela 12</name>\n'
		+ '      <description>Sin acceso para sillas de ruedas</description>\n'
		+ '      ' + KML_GEOMETRIES[listType] + '\n'
		+ '    </Placemark>\n'
		+ '  </Document>\n'
		+ '</kml>\n';
}

ImportGuide.FORMATS = [
	{
		Key: ImportGuide.CSV,
		Label: 'CSV',
		Extensions: ['.csv'],
		MimeType: 'text/csv',
		Summary: 'Un elemento por fila, ubicado por su latitud y longitud. La primera fila es el encabezado; el separador puede ser coma o punto y coma (con coma decimal).',
		Columns: [
			{ Name: 'titulo', Required: true, Note: 'Título del elemento.' },
			{ Name: 'lat', Required: true, Note: 'Latitud en grados decimales.' },
			{ Name: 'lon', Required: true, Note: 'Longitud en grados decimales.' },
			{ Name: 'comentario', Required: false, Note: 'Comentario.' }
		],
		Example: function () { return CSV_EXAMPLE; }
	},
	{
		Key: ImportGuide.GEOJSON,
		Label: 'GeoJSON',
		Extensions: ['.geojson', '.json'],
		MimeType: 'application/geo+json',
		Summary: 'Cada elemento es un «feature»; las zonas no pueden tener huecos.',
		Columns: [
			{ Name: 'title (o name)', Required: true, Note: 'Título del elemento.' },
			{ Name: 'description', Required: false, Note: 'Comentario.' }
		],
		Example: geoJsonExample
	},
	{
		Key: ImportGuide.KML,
		Label: 'KML',
		Extensions: ['.kml'],
		MimeType: 'application/vnd.google-earth.kml+xml',
		Summary: 'Cada «Placemark» es un elemento; las zonas no pueden tener huecos y no se importan los estilos.',
		Columns: [
			{ Name: 'name', Required: true, Note: 'Título del elemento.' },
			{ Name: 'description', Required: false, Note: 'Comentario; si trae HTML se conserva solo el texto.' }
		],
		Example: kmlExample
	}
];

ImportGuide.Find = function (key) {
	for (var n = 0; n < ImportGuide.FORMATS.length; n++) {
		if (ImportGuide.FORMATS[n].Key === key) {
			return ImportGuide.FORMATS[n];
		}
	}
	return null;
};

// Devuelve la clave del formato según la extensión del archivo, o null si no se admite.
ImportGuide.FormatFromFileName = function (fileName) {
	var lower = String(fileName).toLowerCase();
	for (var n = 0; n < ImportGuide.FORMATS.length; n++) {
		var extensions = ImportGuide.FORMATS[n].Extensions;
		for (var e = 0; e < extensions.length; e++) {
			if (lower.length > extensions[e].length && lower.endsWith(extensions[e])) {
				return ImportGuide.FORMATS[n].Key;
			}
		}
	}
	return null;
};

ImportGuide.AcceptedExtensions = function () {
	var all = [];
	for (var n = 0; n < ImportGuide.FORMATS.length; n++) {
		all = all.concat(ImportGuide.FORMATS[n].Extensions);
	}
	return all.join(',');
};

// Formatos que sirven para una lista: el CSV ubica por latitud y longitud, así que solo sirve para puntos.
ImportGuide.FormatsFor = function (listType) {
	return ImportGuide.FORMATS.filter(function (format) {
		return format.Key !== ImportGuide.CSV || ImportGuide.IsPointType(listType);
	});
};

ImportGuide.IsPointType = function (listType) {
	return listType === 'MARKER' || listType === 'COMMENT';
};

// Lo que admite una lista según su tipo, para decirlo en el popup. El archivo no declara tipos: los impone la lista.
ImportGuide.ADMITS = { MARKER: 'puntos', COMMENT: 'puntos', LINE: 'líneas', POLYGON: 'zonas' };

ImportGuide.ModelFile = function (key, listType) {
	var format = ImportGuide.Find(key);
	return { FileName: 'modelo_anotaciones' + format.Extensions[0], MimeType: format.MimeType, Content: format.Example(listType) };
};

// Resumen de lo que se importaría, según la vista previa del servidor.
ImportGuide.SummaryText = function (preview) {
	if (preview.Valid === 0) {
		return 'Ninguna fila es válida: corrija el archivo y vuelva a elegirlo.';
	}
	var text = 'Se importarán ' + preview.Valid + ' de ' + preview.Total + ' elementos.';
	if (preview.ErrorCount > 0) {
		text += ' ' + preview.ErrorCount + ' no se importarán por los errores detallados.';
	}
	return text;
};

ImportGuide.ErrorsOmitted = function (preview) {
	return Math.max(0, preview.ErrorCount - preview.Errors.length);
};
