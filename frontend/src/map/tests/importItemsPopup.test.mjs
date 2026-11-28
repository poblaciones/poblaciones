import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import ImportItems from '@/map/components/popups/importItems.vue';
import err from '@/common/framework/err';

function open(overrides) {
	setupWindow();
	const calls = [];
	const saved = [];
	const options = Object.assign({
		List: { Id: 7, Name: 'Relevamiento', Type: 'MARKER' },
		preview(format, content) {
			calls.push({ kind: 'preview', format: format, content: content });
			return Promise.resolve({ Total: 3, Valid: 2, ErrorCount: 1, Errors: [{ Row: 2, Message: 'Falta el título.' }], Sample: [{ Row: 1, Caption: 'A' }] });
		},
		import(format, content) {
			calls.push({ kind: 'import', format: format, content: content });
			return Promise.resolve({ Imported: 2 });
		},
		saveFile(file) { saved.push(file); }
	}, overrides || {});
	const popup = mountLite(ImportItems, {});
	popup.$refs = { dialog: { show() {}, close() {} } };
	const promise = popup.show(options);
	return { popup: popup, calls: calls, saved: saved, promise: promise };
}

describe('importItems: lectura del archivo');

it('al elegir un archivo CSV pide la vista previa con el formato detectado', () => {
	const ctx = open();
	return ctx.popup.loadContent('puntos.csv', 'titulo,lat,lon\nA,1,2').then(function () {
		expect(ctx.calls).toEqual([{ kind: 'preview', format: 'csv', content: 'titulo,lat,lon\nA,1,2' }]);
		expect(ctx.popup.preview.Valid).toBe(2);
		expect(ctx.popup.canImport).toBe(true);
	});
});

it('un formato no admitido informa el error y no consulta al servidor', () => {
	const ctx = open();
	return ctx.popup.loadContent('capas.shp', 'x').then(function () {
		expect(ctx.popup.error).toBe('El formato del archivo no está admitido. Use CSV, GeoJSON o KML.');
		expect(ctx.calls).toHaveLength(0);
		expect(ctx.popup.canImport).toBe(false);
	});
});

it('si el servidor rechaza el archivo, informa el error y no habilita la importación', () => {
	const ctx = open({ preview() { return Promise.reject(new Error('400')); } });
	err.calls.length = 0;
	return ctx.popup.loadContent('puntos.csv', 'x').then(function () {
		expect(err.calls).toHaveLength(1);
		expect(ctx.popup.canImport).toBe(false);
		expect(ctx.popup.working).toBe(false);
	});
});

it('sin filas válidas no se puede importar', () => {
	const ctx = open({ preview() { return Promise.resolve({ Total: 1, Valid: 0, ErrorCount: 1, Errors: [{ Row: 1, Message: 'x' }], Sample: [] }); } });
	return ctx.popup.loadContent('a.kml', '<kml/>').then(function () {
		expect(ctx.popup.canImport).toBe(false);
	});
});

it('elegir otro archivo descarta la vista previa anterior', () => {
	const ctx = open();
	return ctx.popup.loadContent('puntos.csv', 'x').then(function () {
		return ctx.popup.loadContent('capas.shp', 'x');
	}).then(function () {
		expect(ctx.popup.preview).toBeNull();
	});
});

describe('importItems: importación');

it('importar envía el mismo contenido y formato y muestra el resultado', () => {
	const ctx = open();
	return ctx.popup.loadContent('datos.geojson', '{}').then(function () {
		return ctx.popup.importNow();
	}).then(function () {
		expect(ctx.calls[1]).toEqual({ kind: 'import', format: 'geojson', content: '{}' });
		expect(ctx.popup.importedCount).toBe(2);
	});
});

it('al cerrarse se resuelve con la cantidad importada', () => {
	const ctx = open();
	return ctx.popup.loadContent('datos.geojson', '{}').then(function () {
		return ctx.popup.importNow();
	}).then(function () {
		ctx.popup.onHidden();
		return ctx.promise;
	}).then(function (count) {
		expect(count).toBe(2);
	});
});

it('si se cierra sin importar se resuelve con cero', () => {
	const ctx = open();
	ctx.popup.onHidden();
	return ctx.promise.then(function (count) {
		expect(count).toBe(0);
	});
});

it('si la importación falla, informa el error y permite reintentar', () => {
	const ctx = open({ import() { return Promise.reject(new Error('500')); } });
	err.calls.length = 0;
	return ctx.popup.loadContent('datos.geojson', '{}').then(function () {
		return ctx.popup.importNow();
	}).then(function () {
		expect(err.calls).toHaveLength(1);
		expect(ctx.popup.importedCount).toBe(0);
		expect(ctx.popup.canImport).toBe(true);
	});
});

describe('importItems: ayuda');

it('el archivo modelo del formato mostrado se guarda con su contenido', () => {
	const ctx = open();
	ctx.popup.helpKey = 'csv';
	ctx.popup.downloadModel();
	expect(ctx.saved).toHaveLength(1);
	expect(ctx.saved[0].FileName).toBe('modelo_anotaciones.csv');
});

it('el texto del botón indica cuántos elementos se importan', () => {
	const ctx = open();
	return ctx.popup.loadContent('puntos.csv', 'x').then(function () {
		expect(ctx.popup.importText).toBe('Importar 2 elementos');
	});
});

describe('importItems: formatos según el tipo de la lista');

it('en una lista de líneas no se ofrece CSV y se sugiere GeoJSON', () => {
	const ctx = open({ List: { Id: 8, Name: 'Rutas', Type: 'LINE' } });
	expect(ctx.popup.formats.map(function (f) { return f.Key; })).toEqual(['geojson', 'kml']);
	expect(ctx.popup.helpKey).toBe('geojson');
	expect(ctx.popup.admits).toBe('líneas');
});

it('en una lista de marcadores se sugiere CSV', () => {
	const ctx = open();
	expect(ctx.popup.helpKey).toBe('csv');
	expect(ctx.popup.admits).toBe('puntos');
});
