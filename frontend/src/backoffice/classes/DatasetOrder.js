/** Orden de los datasets de una cartografía: por grupo multinivel, luego de la geografía más general a la más específica. */
export function compareDatasets(a, b) {
	if (a.properties.MultilevelMatrix !== b.properties.MultilevelMatrix) {
		return ('' + a.properties.MultilevelMatrix).localeCompare('' + b.properties.MultilevelMatrix);
	}
	const zoomOfA = minimumZoom(a);
	const zoomOfB = minimumZoom(b);
	if (zoomOfA === zoomOfB) {
		return ('' + a.properties.Caption).localeCompare('' + b.properties.Caption);
	}
	return zoomOfA - zoomOfB;
}

function minimumZoom(dataset) {
	if (dataset.properties.Geography === null) {
		return 0;
	}
	return dataset.properties.Geography.MinZoom;
}
