import speech from '@/common/js/speech';

export default AnnotationTime;

// Tiempos legibles de las anotaciones («Creado hace 2 horas»), con el mismo criterio que el listado de cartografías del BackOffice.
function AnnotationTime() {
}

// timestamp: fecha y hora del servidor («2026-06-09 10:05:00»). Sin valor devuelve texto vacío.
// action: verbo en participio, p. ej. «Creado»; si está vacío, devuelve solo el momento («hace 2 horas»).
AnnotationTime.Ago = function (action, timestamp) {
	if (!timestamp) {
		return '';
	}
	return speech.LogInfoText(timestamp, null, action).trim();
};
