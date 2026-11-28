export default DrawingHints;

// Textos del tooltip que acompaña al cursor durante el dibujado. Cada herramienta explica el paso en que está.
function DrawingHints() {
}

DrawingHints.TOOL_MARKER = 'MARKER';
DrawingHints.TOOL_COMMENT = 'COMMENT';
DrawingHints.TOOL_LINE = 'LINE';
DrawingHints.TOOL_POLYGON = 'POLYGON';
DrawingHints.TOOL_CIRCLE = 'CIRCLE';

const EXIT_TOOL = 'Esc: dejar de anotar.';

// state.Points: puntos ya colocados (línea y zona). state.CenterSet: círculo con el centro fijado.
DrawingHints.TextFor = function (tool, state) {
	switch (tool) {
		case DrawingHints.TOOL_MARKER:
			return ['Clic en el mapa para ubicar el marcador.', EXIT_TOOL].join('\n');
		case DrawingHints.TOOL_COMMENT:
			return ['Clic en el mapa para ubicar el comentario.', EXIT_TOOL].join('\n');
		case DrawingHints.TOOL_LINE:
			return DrawingHints.lineText(state.Points);
		case DrawingHints.TOOL_POLYGON:
			return DrawingHints.polygonText(state.Points);
		case DrawingHints.TOOL_CIRCLE:
			return DrawingHints.circleText(state.CenterSet);
	}
	throw new Error('Herramienta de dibujo desconocida: ' + tool);
};

DrawingHints.lineText = function (points) {
	if (points === 0) {
		return ['Clic para comenzar la línea.', EXIT_TOOL].join('\n');
	}
	if (points === 1) {
		return ['Clic para agregar el siguiente punto.', 'Retroceso: quitar el último punto.', 'Esc: cancelar la línea.'].join('\n');
	}
	return [
		'Clic para agregar puntos.',
		'Para terminar: clic sobre el último punto o Enter.',
		'Retroceso: quitar el último punto.',
		'Esc: cancelar la línea.'
	].join('\n');
};

DrawingHints.polygonText = function (points) {
	if (points === 0) {
		return ['Clic para comenzar la zona.', EXIT_TOOL].join('\n');
	}
	if (points < 3) {
		return [
			'Clic para agregar vértices (se necesitan al menos tres).',
			'Retroceso: quitar el último vértice.',
			'Esc: cancelar la zona.'
		].join('\n');
	}
	return [
		'Clic para agregar vértices.',
		'Para cerrar: clic sobre el primer vértice o Enter.',
		'Retroceso: quitar el último vértice.',
		'Esc: cancelar la zona.'
	].join('\n');
};

DrawingHints.circleText = function (centerSet) {
	if (centerSet) {
		return ['Clic para fijar el radio de la zona.', 'Esc: cancelar.'].join('\n');
	}
	return ['Clic en el centro de la zona.', 'Esc: cancelar.'].join('\n');
};
