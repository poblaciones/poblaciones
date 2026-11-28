import L from 'leaflet';

export default LeafletShapeEditor;

const VERTEX_SIZE = 14;
const MIDPOINT_SIZE = 10;
const MIN_POINTS = { LINE: 2, POLYGON: 3 };
const EDITING_CLASS = 'annotation-editing';

// Edición de la ubicación de un marcador o comentario y de la forma de una línea o zona:
// mover un punto arrastrándolo, agregar uno tocando el punto intermedio de un tramo y quitarlo con doble clic.
// Un solo elemento a la vez; el resultado se confirma con Finish(true) o se descarta con Finish(false).
function LeafletShapeEditor(mapsApi, paneName, renderer) {
	this.mapsApi = mapsApi;
	this.map = mapsApi.map;
	this.paneName = paneName;
	this.renderer = renderer;
	this.session = null;
	this.keyHandler = null;
}

LeafletShapeEditor.prototype.IsActive = function () {
	return this.session !== null;
};

// layer: capa del elemento en el mapa. element: modelo con Type, Color y Geometry ([{ lat, lng }]).
// onEnd se invoca una vez, al terminar por cualquier causa.
LeafletShapeEditor.prototype.Start = function (layer, element, onEnd) {
	if (this.session !== null) {
		this.Finish(false);
	}
	this.session = {
		layer: layer,
		element: element,
		onEnd: onEnd,
		original: element.Geometry.map(function (point) { return { lat: point.lat, lng: point.lng }; }),
		points: null,
		path: null,
		vertices: null,
		midpoints: null
	};
	this.map.getContainer().classList.add(EDITING_CLASS);
	this.mapsApi.SuspendDoubleClickZoom();
	this._startKeyboard();
	if (this._isPoint()) {
		layer.dragging.enable();
		return;
	}
	this._startShape();
};

// Termina la edición. Con accept devuelve la geometría resultante; sin él, el elemento vuelve a su forma original.
LeafletShapeEditor.prototype.Finish = function (accept) {
	var session = this.session;
	if (session === null) {
		return null;
	}
	var result = this._currentPoints();
	if (accept === false) {
		this._restoreOriginal();
		result = null;
	}
	this._removeHandles();
	if (this._isPoint()) {
		session.layer.dragging.disable();
	} else {
		session.layer.addTo(this.map);
	}
	this._stopKeyboard();
	this.mapsApi.RestoreDoubleClickZoom();
	this.map.getContainer().classList.remove(EDITING_CLASS);
	this.session = null;
	if (session.onEnd) {
		session.onEnd();
	}
	return result;
};

LeafletShapeEditor.prototype._isPoint = function () {
	return this.session.element.Type === 'MARKER' || this.session.element.Type === 'COMMENT';
};

LeafletShapeEditor.prototype._currentPoints = function () {
	if (this._isPoint()) {
		var latlng = this.session.layer.getLatLng();
		return [{ lat: latlng.lat, lng: latlng.lng }];
	}
	return this.session.points.map(function (point) { return { lat: point.lat, lng: point.lng }; });
};

LeafletShapeEditor.prototype._restoreOriginal = function () {
	if (this._isPoint()) {
		this.session.layer.setLatLng(this.session.original[0]);
	}
};

LeafletShapeEditor.prototype._startShape = function () {
	var session = this.session;
	session.points = session.original.map(function (point) { return { lat: point.lat, lng: point.lng }; });
	session.layer.remove();
	var color = session.element.Color || '#2196F3';
	var style = { color: color, weight: 3, dashArray: '6, 6', fillOpacity: 0.15, interactive: false, pane: this.paneName, renderer: this.renderer };
	if (session.element.Type === 'POLYGON') {
		session.path = L.polygon(session.points, style);
	} else {
		session.path = L.polyline(session.points, style);
	}
	session.path.addTo(this.map);
	session.vertices = L.layerGroup().addTo(this.map);
	session.midpoints = L.layerGroup().addTo(this.map);
	this._buildHandles();
};

LeafletShapeEditor.prototype._removeHandles = function () {
	var session = this.session;
	if (session.path !== null) {
		this.map.removeLayer(session.path);
		this.map.removeLayer(session.vertices);
		this.map.removeLayer(session.midpoints);
	}
};

LeafletShapeEditor.prototype._buildHandles = function () {
	var session = this.session;
	session.vertices.clearLayers();
	session.midpoints.clearLayers();
	session.path.setLatLngs(session.points);
	for (var n = 0; n < session.points.length; n++) {
		this._addVertex(n);
	}
	for (var s = 0; s < this._segmentCount(); s++) {
		this._addMidpoint(s);
	}
};

LeafletShapeEditor.prototype._segmentCount = function () {
	var count = this.session.points.length;
	if (this.session.element.Type === 'POLYGON') {
		return count;
	}
	return count - 1;
};

LeafletShapeEditor.prototype._handleIcon = function (className, size) {
	return L.divIcon({ className: className, iconSize: [size, size], iconAnchor: [size / 2, size / 2] });
};

LeafletShapeEditor.prototype._addVertex = function (index) {
	var self = this;
	var point = this.session.points[index];
	var marker = L.marker(point, {
		icon: this._handleIcon('mp-annotation-vertex', VERTEX_SIZE), draggable: true, pane: this.paneName, keyboard: false,
		title: 'Arrastre para mover; doble clic para quitar'
	});
	marker.on('drag', function () {
		var latlng = marker.getLatLng();
		self.session.points[index] = { lat: latlng.lat, lng: latlng.lng };
		self.session.path.setLatLngs(self.session.points);
		self._moveMidpoints();
	});
	marker.on('dragend', function () {
		self._buildHandles();
	});
	marker.on('dblclick', function (event) {
		L.DomEvent.stop(event);
		self._removeVertex(index);
	});
	marker.addTo(this.session.vertices);
};

LeafletShapeEditor.prototype._addMidpoint = function (segment) {
	var self = this;
	var marker = L.marker(this._midpointOf(segment), {
		icon: this._handleIcon('mp-annotation-midpoint', MIDPOINT_SIZE), pane: this.paneName, keyboard: false,
		title: 'Toque para agregar un punto'
	});
	marker.segment = segment;
	marker.on('click', function (event) {
		L.DomEvent.stop(event);
		self._insertVertex(segment, marker.getLatLng());
	});
	marker.addTo(this.session.midpoints);
};

LeafletShapeEditor.prototype._midpointOf = function (segment) {
	var points = this.session.points;
	var from = points[segment];
	var to = points[(segment + 1) % points.length];
	return L.latLng((from.lat + to.lat) / 2, (from.lng + to.lng) / 2);
};

LeafletShapeEditor.prototype._moveMidpoints = function () {
	var self = this;
	this.session.midpoints.eachLayer(function (marker) {
		marker.setLatLng(self._midpointOf(marker.segment));
	});
};

LeafletShapeEditor.prototype._insertVertex = function (segment, latlng) {
	this.session.points.splice(segment + 1, 0, { lat: latlng.lat, lng: latlng.lng });
	this._buildHandles();
};

// Una línea conserva al menos dos puntos y una zona, tres.
LeafletShapeEditor.prototype._removeVertex = function (index) {
	if (this.session.points.length <= MIN_POINTS[this.session.element.Type]) {
		return;
	}
	this.session.points.splice(index, 1);
	this._buildHandles();
};

LeafletShapeEditor.prototype._startKeyboard = function () {
	var self = this;
	this.keyHandler = function (event) {
		if (event.key === 'Escape') {
			self.Finish(false);
		}
	};
	document.addEventListener('keydown', this.keyHandler);
};

LeafletShapeEditor.prototype._stopKeyboard = function () {
	document.removeEventListener('keydown', this.keyHandler);
	this.keyHandler = null;
};
