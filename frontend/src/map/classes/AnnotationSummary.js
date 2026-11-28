import AnnotationTypes from '@/map/classes/AnnotationTypes';

export default AnnotationSummary;

// Resumen de un elemento anotado que se muestra sobre él al pasar el cursor por el mapa. No dice el tipo: se ve en el dibujo.
function AnnotationSummary() {
}

AnnotationSummary.MAX_TEXT = 140;

// element: modelo del cliente (Type, Description = título, DescriptionLong = comentario, Date, AuthorName y, en lo recibido, Status).
AnnotationSummary.For = function (element) {
	var title = element.Description;
	if (!title) {
		title = AnnotationTypes.Label(element.Type);
	}
	var meta = [];
	if (element.Date) {
		meta.push(element.Date);
	}
	var author = element.AuthorName;
	if (element.Status !== undefined) {
		if (!author) {
			author = 'Anónimo';
		}
		meta.push('De ' + author);
	} else if (author) {
		meta.push('Por ' + author);
	}
	return { Title: title, Meta: meta.join(' · '), Text: AnnotationSummary.Shorten(element.DescriptionLong) };
};

AnnotationSummary.Shorten = function (text) {
	if (!text) {
		return '';
	}
	var clean = String(text).trim();
	if (clean.length <= AnnotationSummary.MAX_TEXT) {
		return clean;
	}
	return clean.substr(0, AnnotationSummary.MAX_TEXT).trim() + '…';
};
