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

/** Niveles de todas las ediciones, sin repetir y en el orden en que aparecen. */
function levelNames(versions) {
	const names = [];
	for (const version of versions) {
		for (const level of version.Levels) {
			if (!names.includes(level.Name)) {
				names.push(level.Name);
			}
		}
	}
	return names.join(' · ');
}

function indicatorItem(metric) {
	const latest = metric.Versions[metric.Versions.length - 1];
	return {
		Id: metric.Id, Name: metric.Name, Editions: metric.Versions.map((version) => version.Name), Levels: levelNames(metric.Versions),
		Path: '/cartografia/' + latest.WorkId, MapPath: '/map/#/l=' + metric.Id, Versions: null
	};
}

/** Grupos de indicadores listos para mostrar, con la cantidad de cada uno. */
export function indicatorSections(groups) {
	return groups.map(function (group) {
		let count = 0;
		const sources = group.sources.map(function (source) {
			count += source.metrics.length;
			return { caption: source.caption, items: source.metrics.map(indicatorItem) };
		});
		return { key: group.key, caption: group.caption, count: count, sources: sources };
	});
}

export function boundarySections(groups) {
	return groups.map(function (group, position) {
		const items = group.Items.map(function (item) {
			return {
				Id: item.Id, Name: item.Name, Editions: item.Versions.map((version) => version.Name), Levels: '',
				Path: '/delimitacion/' + item.Id, MapPath: '/map/b' + item.Id, Versions: item.Versions
			};
		});
		return { key: 'd' + position, caption: group.Name, count: items.length, sources: [{ caption: '', items: items }] };
	});
}
