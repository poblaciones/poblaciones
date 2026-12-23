import L from 'leaflet';
import { MaplibreGL } from '@maplibre/maplibre-gl-leaflet';

export default BasemapLayers;

// Nombres de ciudades, provincias y demás unidades administrativas: los dibuja el sistema.
// Agregar 'boundary' para ocultar también las líneas de límites.
const HIDDEN_SOURCE_LAYERS = ['place'];

const CARTO_HOST = 'basemaps.cartocdn.com';

// SetBaseMap quita y vuelve a agregar las capas. El contenedor y el estado de zoom de la capa
// original sobreviven a onRemove, y al reagregarla quedaban con la posición de cuando se la quitó.
var BasemapGL = MaplibreGL.extend({
	onAdd: function (map) {
		this._container = null;
		this._zooming = false;
		MaplibreGL.prototype.onAdd.call(this, map);
	}
});

function BasemapLayers(basemapUrls, basemapAttributions) {
	this.basemapUrls = basemapUrls;
	this.basemapAttributions = basemapAttributions;
};

BasemapLayers.VARIANT_WITH_LABELS = 'labels';
BasemapLayers.VARIANT_WITHOUT_LABELS = 'noLabels';
BasemapLayers.VARIANT_ONLY_LABELS = 'onlyLabels';

// Para quienes no dibujan por su cuenta los nombres de lugares (p. ej. el popup de relocalización del backoffice).
BasemapLayers.NO_HIDDEN_SOURCE_LAYERS = [];

// La variante y las capas de origen ocultas solo se aplican a los mapas vectoriales.
BasemapLayers.prototype.CreateLayer = function (name, vectorVariant, hiddenSourceLayers) {
	var url = this.basemapUrls[name];
	var attribution = this.basemapAttributions[name];
	// Una URL con {z} es una plantilla de teselas raster; cualquier otra es el estilo JSON de un mapa vectorial.
	var isRasterBasemap = url.indexOf('{z}') >= 0;
	if (isRasterBasemap) {
		return this.createRasterLayer(url, attribution);
	}
	var hidden = hiddenSourceLayers;
	if (hidden === undefined) {
		hidden = HIDDEN_SOURCE_LAYERS;
	}
	return this.createVectorLayer(url, vectorVariant, attribution, hidden);
};

BasemapLayers.prototype.createRasterLayer = function (tileUrlTemplate, attribution) {
	return new L.TileLayer(tileUrlTemplate, { attribution: attribution });
};

BasemapLayers.prototype.createVectorLayer = function (styleUrl, variant, attribution, hiddenSourceLayers) {
	var loc = this;
	var layer = new BasemapGL({ zIndex: 0, attributionControl: { customAttribution: attribution } });

	// MapLibre destruye su mapa al quitar la capa, por eso el estilo se aplica en cada alta.
	// La variante se resuelve antes de que se creen las capas, para que no haya destello de etiquetas.
	layer.on('add', function () {
		layer.getContainer().style.zIndex = layer.options.zIndex;
		layer.getMaplibreMap().setStyle(styleUrl, {
			diff: false,
			transformStyle: function (previousStyle, fetchedStyle) {
				var variantStyle = loc.buildStyleVariant(fetchedStyle, variant, hiddenSourceLayers);
				if (styleUrl.indexOf(CARTO_HOST) >= 0) {
					return loc.matchCartoRasterScale(variantStyle);
				}
				return variantStyle;
			}
		});
	});

	// Misma interfaz que L.TileLayer: CreateBaseLayers la invoca sin distinguir el tipo de capa.
	layer.setZIndex = function (zIndex) {
		layer.options.zIndex = zIndex;
		if (layer.getContainer()) {
			layer.getContainer().style.zIndex = zIndex;
		}
	};

	return layer;
};

BasemapLayers.prototype.buildStyleVariant = function (style, variant, hiddenSourceLayers) {
	var keptLayers = [];
	for (var layer of style.layers) {
		if (this.isLayerKept(layer, variant, hiddenSourceLayers)) {
			keptLayers.push(layer);
		}
	}
	return Object.assign({}, style, { layers: keptLayers });
};

// El vectorial se dibuja un nivel de zoom por debajo del de Leaflet (teselas de 512 px), y el raster de CARTO
// usa las medidas del nivel de Leaflet. Sin adelantar un nivel, las calles quedan más finas y tenues.
BasemapLayers.prototype.matchCartoRasterScale = function (style) {
	var layers = [];
	for (var layer of style.layers) {
		if (layer.type === 'symbol') {
			layers.push(layer);
		} else {
			layers.push(this.advanceLayerOneZoom(layer));
		}
	}
	return Object.assign({}, style, { layers: layers });
};

BasemapLayers.prototype.advanceLayerOneZoom = function (layer) {
	var advanced = Object.assign({}, layer);
	if (layer.minzoom !== undefined) {
		advanced.minzoom = Math.max(0, layer.minzoom - 1);
	}
	if (layer.maxzoom !== undefined) {
		advanced.maxzoom = Math.max(0, layer.maxzoom - 1);
	}
	if (layer.paint !== undefined) {
		advanced.paint = this.advanceStopsOneZoom(layer.paint);
	}
	if (layer.layout !== undefined) {
		advanced.layout = this.advanceStopsOneZoom(layer.layout);
	}
	return advanced;
};

BasemapLayers.prototype.advanceStopsOneZoom = function (properties) {
	var advanced = {};
	for (var name of Object.keys(properties)) {
		var value = properties[name];
		if (this.isZoomFunction(value)) {
			var stops = [];
			for (var [zoom, output] of value.stops) {
				stops.push([zoom - 1, output]);
			}
			advanced[name] = Object.assign({}, value, { stops: stops });
		} else {
			advanced[name] = value;
		}
	}
	return advanced;
};

// Una función con 'property' tiene en sus paradas valores del dato, no niveles de zoom.
BasemapLayers.prototype.isZoomFunction = function (value) {
	return value !== null && typeof value === 'object'
		&& value.stops !== undefined && value.property === undefined;
};

BasemapLayers.prototype.isLayerKept = function (layer, variant, hiddenSourceLayers) {
	var hidden = hiddenSourceLayers;
	if (hidden === undefined) {
		hidden = HIDDEN_SOURCE_LAYERS;
	}
	if (hidden.includes(layer['source-layer'])) {
		return false;
	}
	if (variant === BasemapLayers.VARIANT_WITH_LABELS) {
		return true;
	}
	if (variant === BasemapLayers.VARIANT_WITHOUT_LABELS) {
		return layer.type !== 'symbol';
	}
	if (variant === BasemapLayers.VARIANT_ONLY_LABELS) {
		return layer.type === 'symbol';
	}
	throw new Error('Variante de mapa base desconocida: ' + variant);
};
