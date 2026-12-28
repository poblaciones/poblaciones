// Ordena y filtra los datos del catálogo del visor.

export function normalize(text) {
	return String(text || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
}

/** Grupos por temática y fuente. El grupo de los más consultados no tiene fuentes. */
export function indicatorGroups(groups) {
	return groups.filter((group) => group.Id !== null).map(function (group) {
		const sources = Object.entries(group.Items).map(([caption, metrics]) => ({ caption: caption, metrics: metrics }));
		return { key: group.Id, caption: group.Name, sources: sources };
	});
}

/** Se busca por nombre, fuente, cartografía y año. */
export function filterGroups(groups, text) {
	const words = normalize(text).split(' ').filter((word) => word !== '');
	if (words.length === 0) {
		return groups;
	}
	const matches = function (parts) {
		const content = normalize(parts.join(' '));
		return words.every((word) => content.includes(word));
	};
	return groups.map(function (group) {
		const sources = group.sources.map(function (source) {
			const metrics = source.metrics.filter(function (metric) {
				const versions = metric.Versions.map((version) => version.Name + ' ' + version.Work);
				return matches([group.caption, source.caption, metric.Name].concat(versions));
			});
			return { caption: source.caption, metrics: metrics };
		}).filter((source) => source.metrics.length > 0);
		return { key: group.key, caption: group.caption, sources: sources };
	}).filter((group) => group.sources.length > 0);
}

export function filterBoundaries(groups, text) {
	const words = normalize(text).split(' ').filter((word) => word !== '');
	return groups.map(function (group) {
		const items = group.Items.filter(function (item) {
			const content = normalize(group.Name + ' ' + item.Name);
			return words.every((word) => content.includes(word));
		});
		return { Name: group.Name, Items: items };
	}).filter((group) => group.Items.length > 0);
}
