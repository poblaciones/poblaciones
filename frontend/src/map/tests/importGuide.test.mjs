import { describe, it, expect } from './_harness.mjs';
import ImportGuide from '@/map/classes/ImportGuide';

describe('ImportGuide: formatos');

it('reconoce el formato por la extensión sin importar mayúsculas', () => {
	expect(ImportGuide.FormatFromFileName('relevamiento.GeoJSON')).toBe('geojson');
	expect(ImportGuide.FormatFromFileName('datos.json')).toBe('geojson');
	expect(ImportGuide.FormatFromFileName('ruta.KML')).toBe('kml');
	expect(ImportGuide.FormatFromFileName('puntos.csv')).toBe('csv');
});

it('no admite otras extensiones ni nombres que son solo la extensión', () => {
	expect(ImportGuide.FormatFromFileName('capas.shp')).toBeNull();
	expect(ImportGuide.FormatFromFileName('datos.xlsx')).toBeNull();
	expect(ImportGuide.FormatFromFileName('.csv')).toBeNull();
});

it('las extensiones aceptadas incluyen las de todos los formatos', () => {
	expect(ImportGuide.AcceptedExtensions()).toBe('.csv,.geojson,.json,.kml');
});

describe('ImportGuide: archivos modelo');

it('el modelo de GeoJSON usa la geometría del tipo de la lista', () => {
	const expected = { MARKER: 'Point', COMMENT: 'Point', LINE: 'LineString', POLYGON: 'Polygon' };
	Object.keys(expected).forEach(function (listType) {
		const model = ImportGuide.ModelFile('geojson', listType);
		const document = JSON.parse(model.Content);
		expect(model.FileName).toBe('modelo_anotaciones.geojson');
		expect(document.features).toHaveLength(1);
		expect(document.features[0].geometry.type).toBe(expected[listType]);
	});
});

it('el modelo de CSV tiene las columnas obligatorias en el encabezado y no declara tipo', () => {
	const header = ImportGuide.ModelFile('csv', 'MARKER').Content.split('\n')[0];
	expect(header).toBe('titulo,comentario,lat,lon');
});

it('el modelo de KML declara el espacio de nombres y un Placemark con la geometría de la lista', () => {
	const content = ImportGuide.ModelFile('kml', 'LINE').Content;
	expect(content.indexOf('http://www.opengis.net/kml/2.2') > -1).toBeTruthy();
	expect(content.indexOf('<Placemark>') > -1).toBeTruthy();
	expect(content.indexOf('<LineString>') > -1).toBeTruthy();
});

it('el primer formato sugerido es CSV, y ninguno ofrece columna de color ni de tipo', () => {
	expect(ImportGuide.FORMATS[0].Key).toBe('csv');
	ImportGuide.FORMATS.forEach(function (format) {
		expect(format.Example('MARKER').indexOf('color') === -1).toBeTruthy();
		expect(format.Columns.filter(function (column) { return column.Name.indexOf('color') !== -1 || column.Name.indexOf('tipo') !== -1; })).toHaveLength(0);
	});
});

it('el CSV solo se ofrece a las listas de puntos', () => {
	expect(ImportGuide.FormatsFor('MARKER').map(function (f) { return f.Key; })).toEqual(['csv', 'geojson', 'kml']);
	expect(ImportGuide.FormatsFor('COMMENT')[0].Key).toBe('csv');
	expect(ImportGuide.FormatsFor('LINE').map(function (f) { return f.Key; })).toEqual(['geojson', 'kml']);
	expect(ImportGuide.FormatsFor('POLYGON')[0].Key).toBe('geojson');
});

it('cada formato indica qué columnas son obligatorias', () => {
	const csv = ImportGuide.Find('csv');
	const required = csv.Columns.filter(function (column) { return column.Required; }).map(function (column) { return column.Name; });
	expect(required).toEqual(['titulo', 'lat', 'lon']);
});

describe('ImportGuide: resumen de la vista previa');

it('informa cuántos se importan y cuántos tienen errores', () => {
	const text = ImportGuide.SummaryText({ Total: 10, Valid: 8, ErrorCount: 2, Errors: [], Sample: [] });
	expect(text).toBe('Se importarán 8 de 10 elementos. 2 no se importarán por los errores detallados.');
});

it('sin errores no los menciona', () => {
	expect(ImportGuide.SummaryText({ Total: 3, Valid: 3, ErrorCount: 0, Errors: [], Sample: [] })).toBe('Se importarán 3 de 3 elementos.');
});

it('sin filas válidas pide corregir el archivo', () => {
	expect(ImportGuide.SummaryText({ Total: 2, Valid: 0, ErrorCount: 2, Errors: [], Sample: [] })).toBe('Ninguna fila es válida: corrija el archivo y vuelva a elegirlo.');
});

it('calcula los errores no listados cuando el servidor informa solo los primeros', () => {
	expect(ImportGuide.ErrorsOmitted({ ErrorCount: 80, Errors: new Array(50) })).toBe(30);
	expect(ImportGuide.ErrorsOmitted({ ErrorCount: 2, Errors: new Array(2) })).toBe(0);
});
