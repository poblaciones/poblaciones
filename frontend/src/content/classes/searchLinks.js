// A dónde lleva cada resultado de la búsqueda.
import { formatNumber, formatShare } from './formats';

export function personPath(person) {
	if (person.Type === 'author') {
		return '/autor/' + person.Slug;
	}
	return '/institucion/' + person.Slug;
}

export function writeFigure(figure) {
	if (figure.Kind === 'P') {
		return formatShare(figure.Value, figure.Total) + ' (' + formatNumber(figure.Value) + ' de ' + formatNumber(figure.Total) + ' ' + figure.Unit + ')';
	}
	if (figure.Kind === 'R') {
		return formatNumber(figure.Value / figure.Total) + ' ' + figure.Unit;
	}
	return formatNumber(figure.Value) + ' ' + figure.Unit;
}
