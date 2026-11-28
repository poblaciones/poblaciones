import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import DrawingHints from '@/map/classes/DrawingHints';
import PolylineDrawing from '@/map/classes/PolylineDrawing';
import err from '@/common/framework/err';
import AnnotationSummary from '@/map/classes/AnnotationSummary';
import LeafletShapeEditor from '@/map/leaflet/LeafletShapeEditor';

const PIN_WIDTH = 24;
const PIN_HEIGHT = 32;
const POINT_TOOLS = { 'draw-marker': 'MARKER', 'draw-comment': 'COMMENT' };
const POLY_TOOLS = { 'draw-polyline': 'LINE', 'draw-polygon': 'POLYGON' };
const DEFAULT_COLOR = '#2196F3';
// Las anotaciones van en un panel propio, por encima de las etiquetas del mapa (tooltipPane, 650) y por debajo de los popups (700).
const PANE_NAME = 'annotations';
const PANE_Z_INDEX = 660;
const COMMENT_COLOR = '#F5B800';
// Distancia del ancla del globo de comentario a su borde superior.
const COMMENT_ICON_TOP = 24;
// Radio en píxeles en que un clic sobre un punto termina el dibujo, y en que se lo toma por un clic repetido.
const FINISH_RADIUS_PX = 10;
const REPEATED_CLICK_RADIUS_PX = 4;

/**
 * LeafletAnnotator - A tool for annotating Leaflet maps with markers, polylines, and polygons
 */
function LeafletAnnotator(mapsAPI) {
	this.mapsAPI = mapsAPI;
	this.map = mapsAPI.map;
	this.container = this.map.getContainer();

	// Collections
	this.elementLayers = new Map(); // Map element IDs to Leaflet layers
	this.elements = new Map(); // Store element data
	this.selectedElementIds = new Set(); // Currently selected elements

	// Drawing state
	this.tempLayer = null; // Marcador provisional de un punto o comentario
	this.poly = null; // PolylineDrawing de la línea o el polígono en curso
	this.shapeLayer = null; // Trazo provisional de la línea o el polígono
	this.vertexGroup = null; // Vértices provisionales
	this.keyHandler = null;
	this.popupOpen = false;
	this.currentMode = 'select'; // select, draw-marker, draw-comment, draw-polyline, draw-polygon
	this.drawingInProgress = false;

	// Styles
	this.selectedStyle = {
		color: '#2196F3',
		weight: 4,
		opacity: 1,
		fillOpacity: 0.3,
		fillColor: '#2196F3'
	};

	// Event handlers
	this.elementClickHandler = null;
	this.elementHoverHandler = null;
	this.elementLeaveHandler = null;
	this.elementDragEndHandler = null;
	this.mapClickHandler = null;
	this.onCompleteDrawHandler = null;

	// Flag to control whether elements can be moved/edited
	this.canEdit = false;

	this.map.createPane(PANE_NAME);
	this.map.getPane(PANE_NAME).style.zIndex = PANE_Z_INDEX;
	this.renderer = L.svg({ pane: PANE_NAME });
	this.shapeEditor = new LeafletShapeEditor(mapsAPI, PANE_NAME, this.renderer);

	// Set up event listeners
	var self = this;
	this.map.on('click', function (event) {
		self._handleMapClick(event);
	});

	this.map.on('mousemove', function (event) {
		self._handleMapMouseMove(event);
	});

	// Initialize with select mode
	this._updateCursor();
}

/**
 * Cambia la herramienta. Fuera de las de dibujo se restauran el zoom por doble clic y el cursor.
 * @param {string} mode - select, draw-marker, draw-comment, draw-polyline o draw-polygon
 */
LeafletAnnotator.prototype.setMode = function (mode) {
	this.shapeEditor.Finish(false);
	if (this.drawingInProgress) {
		this.cancelDrawing();
	}
	this.currentMode = mode;
	this._updateCursor();
	if (this._isDrawMode()) {
		this._startKeyboard();
		this.mapsAPI.SuspendDoubleClickZoom();
		this.mapsAPI.CaptureDrawingClicks();
	} else {
		this._stopKeyboard();
		this.mapsAPI.RestoreDoubleClickZoom();
		this.mapsAPI.ReleaseDrawingClicks();
	}
	this._refreshHint();
};

LeafletAnnotator.prototype._isDrawMode = function () {
	return POINT_TOOLS[this.currentMode] !== undefined || POLY_TOOLS[this.currentMode] !== undefined;
};

LeafletAnnotator.prototype._refreshHint = function () {
	var hint = this.mapsAPI.GetDrawingHint();
	if (this._isDrawMode() === false) {
		hint.Hide();
		return;
	}
	var points = 0;
	if (this.poly !== null) {
		points = this.poly.Count();
	}
	var tool = POINT_TOOLS[this.currentMode];
	if (tool === undefined) {
		tool = POLY_TOOLS[this.currentMode];
	}
	hint.Show(DrawingHints.TextFor(tool, { Points: points }));
};

/**
 * Handle map click events based on current mode
 * @private
 */
LeafletAnnotator.prototype._handleMapClick = function (event) {
	var position = { lat: event.latlng.lat, lng: event.latlng.lng };
	if (this.currentMode === 'select') {
		if (this.mapClickHandler) {
			this.mapClickHandler(position);
		}
		return;
	}
	if (POINT_TOOLS[this.currentMode] !== undefined) {
		this._placePoint(POINT_TOOLS[this.currentMode], position);
		return;
	}
	if (POLY_TOOLS[this.currentMode] !== undefined) {
		this._handlePolyClick(event, position);
	}
};

LeafletAnnotator.prototype._placePoint = function (type, position) {
	var element = {
		Id: 'temp-' + Date.now(),
		Type: type,
		Description: '',
		Geometry: [position],
		Color: DEFAULT_COLOR
	};
	if (type === 'COMMENT') {
		element.Color = COMMENT_COLOR;
	}
	if (type === 'MARKER') {
		element.Description = 'Nuevo elemento';
	}
	this.addTempElement(element);
	this._completeDrawing(element);
};

// Un clic agrega un punto. Un clic sobre el último punto (o el primero, en un polígono) termina el dibujo.
LeafletAnnotator.prototype._handlePolyClick = function (event, position) {
	if (this.poly === null) {
		this.poly = new PolylineDrawing(POLY_TOOLS[this.currentMode]);
		this.drawingInProgress = true;
	}
	if (this._isNearFinishPoint(event.containerPoint)) {
		this._finishPoly();
		return;
	}
	if (this._isNearLastPoint(event.containerPoint)) {
		return;
	}
	this.poly.AddPoint(position);
	this._drawPoly(null);
	this._refreshHint();
};

LeafletAnnotator.prototype._pixelDistance = function (point, containerPoint) {
	return this.map.latLngToContainerPoint(L.latLng(point.lat, point.lng)).distanceTo(containerPoint);
};

LeafletAnnotator.prototype._isNearFinishPoint = function (containerPoint) {
	var points = this.poly.Points();
	var indexes = this.poly.FinishIndexes();
	for (var n = 0; n < indexes.length; n++) {
		if (this._pixelDistance(points[indexes[n]], containerPoint) <= FINISH_RADIUS_PX) {
			return true;
		}
	}
	return false;
};

LeafletAnnotator.prototype._isNearLastPoint = function (containerPoint) {
	var points = this.poly.Points();
	if (points.length === 0) {
		return false;
	}
	return this._pixelDistance(points[points.length - 1], containerPoint) <= REPEATED_CLICK_RADIUS_PX;
};

LeafletAnnotator.prototype._finishPoly = function () {
	var element = {
		Id: 'temp-' + Date.now(),
		Type: this.poly.kind,
		Description: 'Nuevo elemento',
		Geometry: this.poly.Points(),
		Color: DEFAULT_COLOR
	};
	this._drawPoly(null);
	this._completeDrawing(element);
};

// Dibuja el trazo en curso con un vértice por punto; $cursor, si existe, es el tramo hasta el mouse.
LeafletAnnotator.prototype._drawPoly = function (cursor) {
	var points = this.poly.Points();
	var path = points.slice();
	if (cursor !== null) {
		path.push(cursor);
	}
	if (this.shapeLayer === null) {
		this.shapeLayer = this._createPolyShape(this.poly.kind).addTo(this.map);
		this.vertexGroup = L.layerGroup().addTo(this.map);
	}
	this.shapeLayer.setLatLngs(path);
	if (cursor === null) {
		this._drawVertices(points);
	}
};

LeafletAnnotator.prototype._createPolyShape = function (kind) {
	var style = this._baseStyle({ Type: kind, Color: DEFAULT_COLOR });
	style.dashArray = '5, 10';
	style.interactive = false;
	if (kind === 'POLYGON') {
		return L.polygon([], style);
	}
	return L.polyline([], style);
};

// Los vértices que terminan el dibujo se destacan para que se vea dónde hacer el último clic.
LeafletAnnotator.prototype._drawVertices = function (points) {
	this.vertexGroup.clearLayers();
	var finishIndexes = this.poly.FinishIndexes();
	for (var n = 0; n < points.length; n++) {
		var isFinish = finishIndexes.indexOf(n) !== -1;
		var radius = 4;
		var fill = '#fff';
		if (isFinish) {
			radius = 7;
			fill = '#FFD54F';
		}
		L.circleMarker(points[n], {
			radius: radius, color: DEFAULT_COLOR, weight: 2, fillColor: fill, fillOpacity: 1, interactive: false,
			pane: PANE_NAME, renderer: this.renderer
		}).addTo(this.vertexGroup);
	}
};

LeafletAnnotator.prototype._clearPolyLayers = function () {
	if (this.shapeLayer !== null) {
		this.map.removeLayer(this.shapeLayer);
		this.shapeLayer = null;
	}
	if (this.vertexGroup !== null) {
		this.map.removeLayer(this.vertexGroup);
		this.vertexGroup = null;
	}
};

LeafletAnnotator.prototype._handleMapMouseMove = function (event) {
	if (this.poly === null || this.poly.Count() === 0) {
		return;
	}
	this._drawPoly({ lat: event.latlng.lat, lng: event.latlng.lng });
};

LeafletAnnotator.prototype._startKeyboard = function () {
	if (this.keyHandler !== null) {
		return;
	}
	var self = this;
	this.keyHandler = function (event) {
		self._handleKey(event);
	};
	window.addEventListener('keydown', this.keyHandler);
};

LeafletAnnotator.prototype._stopKeyboard = function () {
	if (this.keyHandler === null) {
		return;
	}
	window.removeEventListener('keydown', this.keyHandler);
	this.keyHandler = null;
};

LeafletAnnotator.prototype._isTyping = function (target) {
	var tag = target.tagName;
	return tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || target.isContentEditable === true;
};

// Mientras el popup de alta está abierto, el teclado le pertenece.
LeafletAnnotator.prototype._handleKey = function (event) {
	if (this.popupOpen || this._isTyping(event.target)) {
		return;
	}
	if (event.key === 'Enter') {
		this._finishByKey();
	}
	if (event.key === 'Backspace' || event.key === 'Delete') {
		this._removeLastPoint(event);
	}
	if (event.key === 'Escape') {
		this._escape();
	}
};

LeafletAnnotator.prototype._finishByKey = function () {
	if (this.poly !== null && this.poly.CanFinish()) {
		this._finishPoly();
	}
};

LeafletAnnotator.prototype._removeLastPoint = function (event) {
	if (this.poly === null) {
		return;
	}
	event.preventDefault();
	this.poly.RemoveLast();
	if (this.poly.Count() === 0) {
		this.cancelDrawing();
	} else {
		this._drawPoly(null);
	}
	this._refreshHint();
};

// Esc cancela el trazo en curso; sin trazo, deja de anotar.
LeafletAnnotator.prototype._escape = function () {
	if (this.drawingInProgress) {
		this.cancelDrawing();
		this._refreshHint();
		return;
	}
	window.SegMap.SetSelectionMode('PAN');
};

/**
 * Complete the drawing process and prompt for attributes
 * @private
 */
LeafletAnnotator.prototype._completeDrawing = function (element) {
	this.drawingInProgress = false;
	this.poly = null;
	this._showAttributesPopup(element);
};

// El trazo queda visible mientras se completa el alta; al cerrar el popup se descarta el provisional.
LeafletAnnotator.prototype._showAttributesPopup = function (element) {
	var loc = this;
	this.popupOpen = true;
	this.mapsAPI.GetDrawingHint().Hide();
	var annotations = window.SegMap.Annotations;
	if (annotations.IsReceptionDestination()) {
		annotations.ShowCommentSend(element).then(function () {
			loc._finishAttributesPopup(null);
		});
		return;
	}
	var requestNewList = function () {
		return annotations.RequestNewList(element.Type);
	};
	annotations.EnsureListForType(element.Type).then(function () {
		return window.Popups.AnnotationItem.show(element, annotations.Lists, requestNewList);
	}).then(function (created) {
		loc._finishAttributesPopup(created);
	}, function (error) {
		loc._finishAttributesPopup(null);
		err.errDialog('CreateList', 'crear la lista para el elemento', error);
	});
};

// Al cerrar el popup se descarta el trazo provisional; solo lo guardado en una lista se dibuja.
// Cada herramienta coloca un solo elemento: después se vuelve al modo de navegación.
LeafletAnnotator.prototype._finishAttributesPopup = function (created) {
	this.popupOpen = false;
	this._clearPolyLayers();
	this.removeTempElement();
	if (created !== null && this.onCompleteDrawHandler) {
		this.onCompleteDrawHandler(created);
	}
	window.SegMap.SetSelectionMode('PAN');
	this._refreshHint();
};

/**
 * Set a handler for when drawing is completed
 * @param {Function} handler - Handler function that receives the new element
 */
LeafletAnnotator.prototype.onCompleteDrawing = function (handler) {
	this.onCompleteDrawHandler = handler;
};

/**
 * Cancela el trazo en curso y conserva la herramienta activa.
 */
LeafletAnnotator.prototype.cancelDrawing = function () {
	this._clearPolyLayers();
	this.removeTempElement();
	this.poly = null;
	this.drawingInProgress = false;
};

/**
 * Update an existing element
 * @param {Object} element - The element with updated properties
 */
LeafletAnnotator.prototype.updateElement = function (element) {
	// Remove existing element
	if (this.elementLayers.has(element.Id)) {
		this.removeElement(element.Id);
	}
	// Add updated element
	return this.addElement(element);
};

/**
 * Remove an element from the map
 * @param {string} elementId - The ID of the element to remove
 */
LeafletAnnotator.prototype.removeElement = function (elementId) {
	var layer = this.elementLayers.get(elementId);
	if (layer) {
		this.map.removeLayer(layer);
		this.elementLayers.delete(elementId);
		this.elements.delete(elementId);
		this.selectedElementIds.delete(elementId);
	}
};

/**
 * Clear all elements from the map
 */
LeafletAnnotator.prototype.clearElements = function () {
	var self = this;
	this.shapeEditor.Finish(false);
	// Remove all elements from map
	this.elementLayers.forEach(function (layer) {
		self.map.removeLayer(layer);
	});

	// Clear collections
	this.elementLayers.clear();
	this.elements.clear();
	this.selectedElementIds.clear();
};

/**
 * Estilo base de líneas y zonas. Los marcadores y los comentarios son íconos (ver _buildPinLayer y _buildCommentLayer).
 */
LeafletAnnotator.prototype._baseStyle = function (element) {
	var color = element.Color || DEFAULT_COLOR;
	var style = { color: color, weight: 3, opacity: 0.8 };
	if (element.Type === 'POLYGON') {
		style = { color: color, weight: 2, opacity: 0.8, fillOpacity: 0.3, fillColor: color };
	}
	style.pane = PANE_NAME;
	style.renderer = this.renderer;
	return style;
};

LeafletAnnotator.prototype._buildLayer = function (element) {
	if (element.Type === 'COMMENT') {
		return this._buildCommentLayer(element);
	}
	var style = this._baseStyle(element);
	if (element.Type === 'LINE') {
		return L.polyline(element.Geometry, style);
	}
	if (element.Type === 'POLYGON') {
		return L.polygon(element.Geometry, style);
	}
	return this._buildPinLayer(element);
};

// Chinche con la punta sobre la posición del marcador, del color de su lista.
LeafletAnnotator.prototype._buildPinLayer = function (element) {
	var color = element.Color || DEFAULT_COLOR;
	var icon = L.divIcon({
		className: 'mp-annotation-pin',
		html: '<svg width="' + PIN_WIDTH + '" height="' + PIN_HEIGHT + '" viewBox="0 0 24 32" aria-hidden="true">'
			+ '<path d="M12 1C5.9 1 1 5.8 1 11.8 1 19.6 12 31 12 31s11-11.4 11-19.2C23 5.8 18.1 1 12 1z" fill="' + color + '" stroke="#fff" stroke-width="2"/>'
			+ '<circle cx="12" cy="11.8" r="4" fill="#fff"/></svg>',
		iconSize: [PIN_WIDTH, PIN_HEIGHT],
		iconAnchor: [PIN_WIDTH / 2, PIN_HEIGHT],
		tooltipAnchor: [0, -PIN_HEIGHT]
	});
	return L.marker(element.Geometry[0], { icon: icon, pane: PANE_NAME, keyboard: false, bubblingMouseEvents: true });
};

// Globo de diálogo, amarillo salvo que la lista tenga otro color, con la punta sobre la posición del comentario.
LeafletAnnotator.prototype._buildCommentLayer = function (element) {
	var color = element.Color || COMMENT_COLOR;
	var icon = L.divIcon({
		className: 'mp-annotation-comment',
		html: '<i class="fas fa-comment" style="color: ' + color + '"></i>',
		iconSize: [26, 24],
		iconAnchor: [5, 23],
		tooltipAnchor: [8, -COMMENT_ICON_TOP]
	});
	// Los marcadores de Leaflet no pasan el clic al mapa: con una herramienta activa debe llegar, para dibujar encima.
	return L.marker(element.Geometry[0], { icon: icon, pane: PANE_NAME, keyboard: false, bubblingMouseEvents: true });
};

// Los comentarios y los marcadores no tienen estilo vectorial: la selección se marca con una clase sobre el ícono.
LeafletAnnotator.prototype._setLayerSelected = function (layer, element, selected) {
	if (layer.setStyle === undefined) {
		var icon = layer.getElement();
		if (icon) {
			icon.classList.toggle('is-selected', selected);
		}
		return;
	}
	if (selected) {
		layer.setStyle(this.selectedStyle);
		layer.bringToFront();
	} else {
		layer.setStyle(this._baseStyle(element));
	}
};

/**
 * Add a temporary element (for drawing preview)
 * @param {Object} element - The element to add temporarily
 */
LeafletAnnotator.prototype.addTempElement = function (element) {
	this.removeTempElement();
	this.tempLayer = this._buildLayer(element).addTo(this.map);
};

/**
 * Dibuja un elemento guardado.
 * @param {Object} element - Id, Type, Geometry y Color
 */
LeafletAnnotator.prototype.addElement = function (element) {
	var layer = this._buildLayer(element);
	layer.elementId = element.Id;
	layer.addTo(this.map);
	this._setupLayerEvents(layer);
	this._bindSummary(layer, element);
	this.elementLayers.set(element.Id, layer);
	this.elements.set(element.Id, element);
	return layer;
};

// Resumen flotante al pasar el cursor. Va en el panel de popups, por encima de las anotaciones;
// durante un dibujo se oculta por CSS (.drawing-active). Se arma con nodos de texto: el contenido lo escriben usuarios.
// No sigue al cursor: queda fijo sobre el marcador o sobre el centro de la línea o la zona mientras el cursor esté encima.
LeafletAnnotator.prototype._bindSummary = function (layer, element) {
	var summary = AnnotationSummary.For(element);
	var node = document.createElement('div');
	var title = document.createElement('div');
	title.className = 'mp-annotation-tooltip-title';
	title.textContent = summary.Title;
	node.appendChild(title);
	var meta = document.createElement('div');
	meta.className = 'mp-annotation-tooltip-meta';
	meta.textContent = summary.Meta;
	node.appendChild(meta);
	if (summary.Text !== '') {
		var text = document.createElement('div');
		text.className = 'mp-annotation-tooltip-text';
		text.textContent = summary.Text;
		node.appendChild(text);
	}
	layer.bindTooltip(node, { sticky: false, direction: 'top', offset: [0, -4], opacity: 1, pane: 'popupPane', className: 'mp-annotation-tooltip' });
};

/**
 * Remove the temporary element
 */
LeafletAnnotator.prototype.removeTempElement = function () {
	if (this.tempLayer) {
		this.map.removeLayer(this.tempLayer);
		this.tempLayer = null;
	}
};

/**
 * Select an element
 * @param {string} elementId - The ID of the element to select
 */
LeafletAnnotator.prototype.selectElement = function (elementId) {
	var layer = this.elementLayers.get(elementId);
	if (layer) {
		this.selectedElementIds.add(elementId);
		this._setLayerSelected(layer, this.elements.get(elementId), true);
	}
};

/**
 * Deselect an element
 * @param {string} elementId - The ID of the element to deselect
 */
LeafletAnnotator.prototype.deselectElement = function (elementId) {
	var layer = this.elementLayers.get(elementId);
	var element = this.elements.get(elementId);

	if (layer && element) {
		this.selectedElementIds.delete(elementId);
		this._setLayerSelected(layer, element, false);
	}
};

/**
 * Clear all selected elements
 */
LeafletAnnotator.prototype.clearSelection = function () {
	var self = this;
	// Deselect all elements
	this.selectedElementIds.forEach(function (elementId) {
		self.deselectElement(elementId);
	});
	this.selectedElementIds.clear();
};

/**
 * Center the map on an element
 * @param {Object} element - The element to center on
 */
LeafletAnnotator.prototype.centerOnElement = function (element) {
	if (!element || !element.Geometry || element.Geometry.length === 0) {
		return;
	}

	if (element.Type === 'MARKER' || element.Type === 'COMMENT') {
		this.map.setView(element.Geometry[0], 15);
	} else {
		// Create bounds around polyline or polygon
		var bounds = L.latLngBounds(element.Geometry);
		this.map.fitBounds(bounds, {
			padding: [50, 50],
			maxZoom: 15
		});
	}
};

/**
 * Clean up resources when no longer needed
 */
LeafletAnnotator.prototype.destroy = function () {
	// Remove temporary elements
	this.removeTempElement();

	// Clear all elements
	this.clearElements();

	// Remove event listeners (if needed)
};

/**
 * Update the cursor style based on current mode
 * @private
 */
LeafletAnnotator.prototype._updateCursor = function () {
	// Set cursor based on current mode
	switch (this.currentMode) {
		case 'select':
			window.SegMap.SetCursor('default');
			break;
		case 'draw-marker':
		case 'draw-comment':
		case 'draw-polyline':
		case 'draw-polygon':
			window.SegMap.SetCursor('crosshair');
			break;
		case 'delete':
			window.SegMap.SetCursor('not-allowed');
			break;
		default:
			window.SegMap.SetCursor('default');
	}
};

/**
 * Set up event handlers for a layer
 * @private
 */
LeafletAnnotator.prototype._setupLayerEvents = function (layer) {
	var self = this;

	// Con una herramienta de dibujo activa, el clic sigue de largo al mapa: se puede dibujar sobre otro elemento.
	layer.on('click', function (event) {
		if (self.elementClickHandler && self.currentMode === 'select' && self.shapeEditor.IsActive() === false) {
			L.DomEvent.stopPropagation(event);
			self.elementClickHandler(layer.elementId, event);
		}
	});

	// Mouseover/out for hover effects
	layer.on('mouseover', function (event) {
		if (self.elementHoverHandler) {
			var position = {
				top: event.originalEvent.clientY + 10,
				left: event.originalEvent.clientX + 10
			};
			self.elementHoverHandler(layer.elementId, position);
		}

		// Apply hover style unless already selected
		if (layer.setStyle && !self.selectedElementIds.has(layer.elementId)) {
			layer.setStyle({
				weight: layer.options.weight + 1,
				opacity: Math.min(1, layer.options.opacity + 0.1)
			});
		}
	});

	layer.on('mouseout', function (event) {
		if (self.elementLeaveHandler) {
			self.elementLeaveHandler();
		}

		// Remove hover style if not selected
		var element = self.elements.get(layer.elementId);
		if (layer.setStyle && !self.selectedElementIds.has(layer.elementId) && element) {
			layer.setStyle(self._baseStyle(element));
		}
	});
};

// Empieza a editar la ubicación o la forma de un elemento; devuelve false si no está en el mapa.
// onEnd se invoca al terminar la edición, por cualquier causa.
LeafletAnnotator.prototype.startShapeEdit = function (elementId, onEnd) {
	var layer = this.elementLayers.get(elementId);
	if (layer === undefined) {
		return false;
	}
	this.clearSelection();
	this.shapeEditor.Start(layer, this.elements.get(elementId), onEnd);
	return true;
};

/**
 * Termina la edición de forma. Con accept devuelve la geometría nueva ([{ lat, lng }]); sin él, descarta los cambios.
 */
LeafletAnnotator.prototype.finishShapeEdit = function (accept) {
	return this.shapeEditor.Finish(accept);
};

/**
 * Set a handler for element drag end events
 * @param {Function} handler - Handler function
 */
LeafletAnnotator.prototype.onElementDragEnd = function (handler) {
	this.elementDragEndHandler = handler;
};

/**
 * Set a handler for element click events
 * @param {Function} handler - Handler function
 */
LeafletAnnotator.prototype.onElementClick = function (handler) {
	this.elementClickHandler = handler;
};

/**
 * Set a handler for element hover events
 * @param {Function} handler - Handler function
 */
LeafletAnnotator.prototype.onElementHover = function (handler) {
	this.elementHoverHandler = handler;
};

/**
 * Set a handler for element leave events
 * @param {Function} handler - Handler function
 */
LeafletAnnotator.prototype.onElementLeave = function (handler) {
	this.elementLeaveHandler = handler;
};

/**
 * Set a handler for map click events
 * @param {Function} handler - Handler function
 */
LeafletAnnotator.prototype.onMapClick = function (handler) {
	this.mapClickHandler = handler;
};

/**
 * Enable or disable editing for all elements
 * @param {boolean} enabled - Whether editing should be enabled
 */
LeafletAnnotator.prototype.setEditingEnabled = function (enabled) {
	var self = this;
	// Update the editing flag
	this.canEdit = enabled;

	// Update marker draggable state
	this.elementLayers.forEach(function (layer, elementId) {
		var element = self.elements.get(elementId);
		if (!element) return;

		if (enabled) {
			self._makeLayerEditable(layer, element);
		} else if (layer.editing && layer.editing.enabled()) {
			layer.editing.disable();
		}
	});
};

/**
 * Make a layer editable
 * @private
 */
LeafletAnnotator.prototype._makeLayerEditable = function (layer, element) {
	var self = this;
	if (!layer.editing) {
		return;
	}
	layer.editing.enable();
	var notifyChange = function () {
		var updatedElement = Object.assign({}, element, { Geometry: self._readGeometry(layer, element) });
		if (self.elementDragEndHandler) {
			self.elementDragEndHandler(updatedElement);
		}
	};
	layer.on('editend', notifyChange);
	layer.on('dragend', notifyChange);
};

// Los polígonos devuelven sus anillos anidados: se toma el exterior.
LeafletAnnotator.prototype._readGeometry = function (layer, element) {
	var latlngs = layer.getLatLngs();
	if (element.Type === 'POLYGON') {
		latlngs = latlngs[0];
	}
	return latlngs.map(function (latlng) {
		return { lat: latlng.lat, lng: latlng.lng };
	});
};

// Export the constructor
export default LeafletAnnotator;
