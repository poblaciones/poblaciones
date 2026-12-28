// Descarga por pasos, con los mismos servicios que usa el visor.
import Api from './Api';

const MAX_STEPS = 1000;

const SERVICES = {
	metric: { start: 'StartDatasetDownload', step: 'StepDatasetDownload', file: 'GetDatasetFile' },
	boundary: { start: 'StartBoundaryDownload', step: 'StepBoundaryDownload', file: 'GetBoundaryFile' }
};

/** @param params parámetros del pedido, incluido el formato «t» */
export async function downloadFile(kind, params, onProgress) {
	const services = SERVICES[kind];
	let state = await Api.getWithSession('/services/download/' + services.start, params);
	let steps = 0;
	while (state.done === false) {
		if (steps >= MAX_STEPS) {
			throw new Error('La generación del archivo no terminó.');
		}
		if (state.totalSlices) {
			onProgress(Math.floor(state.slice * 100 / state.totalSlices));
		}
		state = await Api.getWithSession('/services/download/' + services.step, { k: state.key });
		steps++;
	}
	window.location.href = window.host + '/services/download/' + services.file + '?' + new URLSearchParams(params).toString();
}

export const DATA_FORMATS = [
	{ key: 'c', name: 'Texto', extension: 'CSV' },
	{ key: 'x', name: 'Excel', extension: 'XLSX' },
	{ key: 's', name: 'SPSS', extension: 'SAV' },
	{ key: 't', name: 'Stata', extension: 'DTA' },
	{ key: 'r', name: 'R', extension: 'RDATA' }
];

export const LOCATION_FORMATS = [
	{ key: 'h', name: 'Shapefile', extension: 'SHP' },
	{ key: 'g', name: 'GeoPackage', extension: 'GPKG' }
];

export const GEOMETRY_FORMATS = [
	{ key: 'cw', name: 'Texto con WKT', extension: 'CSV' },
	{ key: 'hw', name: 'Shapefile', extension: 'SHP' },
	{ key: 'gw', name: 'GeoPackage', extension: 'GPKG' }
];
