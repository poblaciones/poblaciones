import { describe, it, expect } from './_harness.mjs';
import BasemapLayers from '@/map/leaflet/BasemapLayers';

const layers = new BasemapLayers({}, {});

function cartoLikeStyle() {
	return {
		version: 8,
		layers: [
			{ id: 'background', type: 'background', paint: { 'background-color': '#fafaf8' } },
			{ id: 'road_sec_case', type: 'line', minzoom: 11, maxzoom: 24,
				paint: { 'line-width': { stops: [[11, 0.5], [12, 1.5]] }, 'line-color': '#e6e6e6' },
				layout: { 'line-cap': 'round' } },
			{ id: 'landcover', type: 'fill', minzoom: 0, paint: { 'fill-opacity': 1 } },
			{ id: 'roadname', type: 'symbol', minzoom: 12, layout: { 'text-size': { stops: [[9, 8], [10, 9]] } } },
		],
	};
}

function layerById(style, id) {
	return style.layers.filter(function (layer) { return layer.id === id; })[0];
}

describe('BasemapLayers.matchCartoRasterScale: medidas un nivel antes, como el raster de CARTO');

it('adelanta un nivel las paradas y los límites de zoom', () => {
	const road = layerById(layers.matchCartoRasterScale(cartoLikeStyle()), 'road_sec_case');
	expect(road.paint['line-width'].stops).toEqual([[10, 0.5], [11, 1.5]]);
	expect(road.minzoom).toBe(10);
	expect(road.maxzoom).toBe(23);
});

it('conserva los valores constantes y no baja de zoom cero', () => {
	const result = layers.matchCartoRasterScale(cartoLikeStyle());
	expect(layerById(result, 'road_sec_case').paint['line-color']).toBe('#e6e6e6');
	expect(layerById(result, 'road_sec_case').layout['line-cap']).toBe('round');
	expect(layerById(result, 'landcover').minzoom).toBe(0);
});

it('no cambia los textos', () => {
	const label = layerById(layers.matchCartoRasterScale(cartoLikeStyle()), 'roadname');
	expect(label).toEqual(cartoLikeStyle().layers[3]);
});

it('no corre las paradas de las funciones por atributo', () => {
	const style = { layers: [{ id: 'a', type: 'fill',
		paint: { 'fill-opacity': { property: 'rank', stops: [[1, 0.2], [2, 0.4]] } } }] };
	const result = layers.matchCartoRasterScale(style);
	expect(result.layers[0].paint['fill-opacity'].stops).toEqual([[1, 0.2], [2, 0.4]]);
});

it('no modifica el estilo recibido', () => {
	const style = cartoLikeStyle();
	layers.matchCartoRasterScale(style);
	expect(style).toEqual(cartoLikeStyle());
});
