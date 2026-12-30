// Filtrado de los textos de las videografías: sin dependencias, para poder probarlo.

export const STATUS_CAPTIONS = { A: 'Aprobado', P: 'Propuesto', R: 'Retirado' };

export const STYLE_GROUP_CAPTIONS = { color: 'Color de fondo', musica: 'Música', paleta: 'Paleta', portada: 'Portada', titulos: 'Títulos' };

const STYLE_CAPTIONS = { petroleo: 'Petróleo', indigo: 'Índigo' };

const STYLE_GROUP_ORDER = ['titulos', 'portada', 'paleta', 'musica', 'color'];

/** Los estilos agrupados por clase, en el orden en que se muestran. */
export function orderedStyleGroups(styles) {
	const groups = [];
	for (const kind of STYLE_GROUP_ORDER) {
		const ofKind = styles.filter((style) => style.Kind === kind);
		if (ofKind.length > 0) {
			groups.push({ Kind: kind, Styles: ofKind });
		}
	}
	return groups;
}

/** «celeste_verde» se lee «Celeste y verde». */
export function styleCaption(key) {
	if (STYLE_CAPTIONS[key]) {
		return STYLE_CAPTIONS[key];
	}
	const words = key.split('_').join(' y ');
	return words.charAt(0).toUpperCase() + words.slice(1);
}

/** El grupo identifica de dónde sale la frase: una estrategia, una plantilla o los textos generales. */
export function groupOf(text) {
	if (text.Strategy && text.Card) {
		return text.Strategy + ' / ' + text.Card;
	}
	if (text.Strategy) {
		return text.Strategy;
	}
	if (text.Template) {
		return 'Plantilla: ' + text.Template;
	}
	return 'Generales';
}

export function filterTexts(texts, filter) {
	const search = filter.search.trim().toLowerCase();
	return texts.filter((text) => {
		if (filter.status !== '' && text.Status !== filter.status) {
			return false;
		}
		if (filter.group !== '' && groupOf(text) !== filter.group) {
			return false;
		}
		return search === '' || text.Text.toLowerCase().includes(search);
	});
}

export function describeReport(report, topicCaptions) {
	return Object.keys(report.topics).sort().map((key) => {
		let caption = key;
		if (topicCaptions[key]) {
			caption = topicCaptions[key];
		}
		return Object.assign({ Topic: caption }, report.topics[key]);
	});
}

/** Cuántas videografías cambiarían: con otras cifras, con otro contenido o retiradas. */
export function countChanges(report) {
	let changes = 0;
	for (const counts of Object.values(report.topics)) {
		changes += (counts.cifras || 0) + (counts.contenido || 0) + (counts.retiradas || 0);
	}
	return changes;
}

export function describePending(changes, missingPlaces) {
	const found = [];
	if (changes > 0) {
		found.push(quantity(changes, 'cambio', 'cambios'));
	}
	if (missingPlaces > 0) {
		found.push(quantity(missingPlaces, 'lugar sin videografías', 'lugares sin videografías'));
	}
	if (found.length === 0) {
		return 'No hay cambios para actualizar.';
	}
	return 'Hay ' + found.join(' y ') + '. Es recomendable hacer una actualización.';
}

function quantity(count, singular, plural) {
	if (count === 1) {
		return '1 ' + singular;
	}
	return count + ' ' + plural;
}
