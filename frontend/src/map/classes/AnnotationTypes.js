export default AnnotationTypes;

// Tipos de elemento anotado: nombres, orden de presentación, íconos y colores.
// Cada lista admite un solo tipo. Los comentarios van primero en menús y listas.
// Las vistas guardan la dirección del visor y no tienen reflejo en el mapa: son favoritos de navegación.
function AnnotationTypes() {
}

AnnotationTypes.COMMENT = 'COMMENT';
AnnotationTypes.MARKER = 'MARKER';
AnnotationTypes.LINE = 'LINE';
AnnotationTypes.POLYGON = 'POLYGON';
AnnotationTypes.VIEW = 'VIEW';

AnnotationTypes.ORDER = ['COMMENT', 'MARKER', 'LINE', 'POLYGON', 'VIEW'];

AnnotationTypes.LABELS = { COMMENT: 'Comentario', MARKER: 'Marcador', LINE: 'Línea', POLYGON: 'Zona', VIEW: 'Vista' };

AnnotationTypes.PLURALS = { COMMENT: 'Comentarios', MARKER: 'Marcadores', LINE: 'Líneas', POLYGON: 'Zonas', VIEW: 'Vistas' };

AnnotationTypes.DEFAULT_LIST_NAMES = { COMMENT: 'Mis comentarios', MARKER: 'Mis marcadores', LINE: 'Mis líneas', POLYGON: 'Mis zonas', VIEW: 'Mis vistas' };

// Menús de dibujo: cada herramienta se nombra por su acción y la línea va al final.
AnnotationTypes.MENU_ORDER = ['COMMENT', 'MARKER', 'POLYGON', 'LINE'];

AnnotationTypes.ACTION_LABELS = { COMMENT: 'Comentar', MARKER: 'Agregar marcador', POLYGON: 'Agregar zona', LINE: 'Dibujar línea', VIEW: 'Guardar vista' };

AnnotationTypes.ICONS = { COMMENT: 'fas fa-comment', MARKER: 'fas fa-map-marker-alt', LINE: 'fas fa-slash', POLYGON: 'fas fa-draw-polygon', VIEW: 'fas fa-bookmark' };

// Ícono del botón y del menú de anotaciones: una nota adhesiva.
AnnotationTypes.ANNOTATIONS_ICON = 'fas fa-sticky-note';

// Color por defecto de las listas de comentarios, que se puede cambiar; lo recibido siempre se ve de este color.
AnnotationTypes.COMMENT_COLOR = '#F5B800';

// Colores que se ofrecen para las demás listas, en mayúsculas. No incluyen tonos cercanos al de los comentarios.
AnnotationTypes.LIST_COLORS = ['#E53935', '#2196F3', '#8E24AA', '#43A047', '#00ACC1', '#E91E63', '#6D4C41', '#3F51B5'];

// Colores que se ofrecen al configurar una lista: el de los comentarios y la paleta de las demás.
AnnotationTypes.COLOR_CHOICES = [AnnotationTypes.COMMENT_COLOR].concat(AnnotationTypes.LIST_COLORS);

// Color inicial de una lista nueva según su tipo; las que no son de comentarios lo reemplazan por el primero sin uso.
AnnotationTypes.DefaultColor = function (type) {
	if (type === AnnotationTypes.COMMENT) {
		return AnnotationTypes.COMMENT_COLOR;
	}
	return AnnotationTypes.LIST_COLORS[0];
};

// Colores de las listas por defecto: marcadores en rojo, líneas en azul, zonas en violeta y vistas en verde.
AnnotationTypes.DEFAULT_LIST_COLORS = { MARKER: '#E53935', LINE: '#2196F3', POLYGON: '#8E24AA', VIEW: '#43A047' };

// Los elementos con forma se dibujan en el mapa; las vistas solo existen en las listas.
AnnotationTypes.HasGeometry = function (type) {
	return type !== AnnotationTypes.VIEW;
};

AnnotationTypes.Label = function (type) {
	return AnnotationTypes.LABELS[type];
};

AnnotationTypes.Position = function (type) {
	return AnnotationTypes.ORDER.indexOf(type);
};
