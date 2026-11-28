export default PolylineDrawing;

// Estado de una línea o un polígono mientras se dibuja punto a punto.
// Los puntos son { lat, lng }. Cerrar un polígono no repite el primer punto.
function PolylineDrawing(kind) {
	if (kind !== PolylineDrawing.LINE && kind !== PolylineDrawing.POLYGON) {
		throw new Error('Tipo de dibujo desconocido: ' + kind);
	}
	this.kind = kind;
	this.points = [];
}

PolylineDrawing.LINE = 'LINE';
PolylineDrawing.POLYGON = 'POLYGON';

PolylineDrawing.prototype.MinPoints = function () {
	if (this.kind === PolylineDrawing.POLYGON) {
		return 3;
	}
	return 2;
};

PolylineDrawing.prototype.Count = function () {
	return this.points.length;
};

PolylineDrawing.prototype.Points = function () {
	return this.points.slice();
};

PolylineDrawing.prototype.AddPoint = function (point) {
	this.points.push({ lat: point.lat, lng: point.lng });
};

PolylineDrawing.prototype.RemoveLast = function () {
	this.points.pop();
};

PolylineDrawing.prototype.CanFinish = function () {
	return this.points.length >= this.MinPoints();
};

// Índices de los puntos sobre los que un clic termina el dibujo: el último y, en el polígono, también el primero.
PolylineDrawing.prototype.FinishIndexes = function () {
	if (this.CanFinish() === false) {
		return [];
	}
	var last = this.points.length - 1;
	if (this.kind === PolylineDrawing.POLYGON) {
		return [last, 0];
	}
	return [last];
};
