/** Cartografías y delimitaciones que se pueden vincular a un contenido. */
export function normalizeSource(source) {
	if (source.WorkId) {
		return { WorkId: Number(source.WorkId), BoundaryId: null, Caption: source.WorkCaption || source.Caption };
	}
	return { WorkId: null, BoundaryId: Number(source.BoundaryId), Caption: source.BoundaryCaption || source.Caption };
}

export function sourceKey(source) {
	if (source.WorkId) {
		return 'w' + source.WorkId;
	}
	return 'b' + source.BoundaryId;
}

export function sourceLabel(source) {
	let kind = 'Delimitación';
	if (source.WorkId) {
		kind = 'Cartografía';
	}
	if (!source.Caption) {
		return kind + ' que ya no está disponible';
	}
	return kind + ': ' + source.Caption;
}
