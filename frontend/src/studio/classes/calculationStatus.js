function counted(amount, singular, plural) {
	if (amount === 1) {
		return '1 ' + singular;
	}
	return amount + ' ' + plural;
}

export function describeCalculationStatus(status) {
	const lines = [];
	if (status.NewPlaces > 0) {
		lines.push(counted(status.NewPlaces, 'lugar nuevo sin registrar', 'lugares nuevos sin registrar'));
	}
	if (status.RemovedPlaces > 0) {
		lines.push(counted(status.RemovedPlaces, 'lugar que ya no corresponde', 'lugares que ya no corresponden'));
	}
	if (status.ChangedPlaces > 0) {
		lines.push(counted(status.ChangedPlaces, 'lugar con otro nombre o nivel', 'lugares con otro nombre o nivel'));
	}
	if (status.LevelsChanged) {
		lines.push('Cambiaron los niveles o sus excepciones');
	}
	if (status.PendingVersions > 0) {
		lines.push(counted(status.PendingVersions, 'edición de indicador sin calcular', 'ediciones de indicadores sin calcular'));
	}
	return lines;
}
