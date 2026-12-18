// Búsqueda de ítems y ramas sobre un catálogo (CatalogTree). Cada instancia
// guarda el índice de palabras de sus ítems: conviene crearla una vez por
// catálogo y reutilizarla entre búsquedas.

import CatalogMatcher from './CatalogMatcher';

export default CatalogSearch;

// options.RebuildInfo(item, container, parentName): reconstruye el Info del
// tooltip de un indicador cuyas series se completaron al fusionar repetidos.
function CatalogSearch(tree, options) {
	this.tree = tree;
	this.matcher = new CatalogMatcher();
	this.rebuildInfo = null;
	if (options && options.RebuildInfo) {
		this.rebuildInfo = options.RebuildInfo;
	}
}

// Hojas bajo `node` (o de todo el catálogo si es null) que coinciden con el
// texto, como { item, container }. Primero las que coinciden por nombre o
// código, después las que necesitan el subtítulo (la segunda línea de la fila)
// después las de palabras clave y al final las que solo coinciden por nombres
// de variables del indicador (p. ej. un candidato). Un mismo
// indicador puede figurar en varias categorías (p. ej. "más usados"), por lo
// que se deduplica por Id conservando la primera aparición.
//
// En la búsqueda sobre todo el catálogo (node null), antes de deduplicar se
// unen las series (Versions) de las apariciones de un mismo indicador: una
// categoría como "Mis indicadores" trae solo las series de las cartografías
// del usuario, pero al elegirlo se agregan todas las disponibles.
//
// Las coincidencias por keyword llevan además `keywordMatch` en el entry: el
// resultado de CatalogMatcher.KeywordMatch, para que SearchResultRows pueda
// armar el snippet con la palabra que anticipa de qué fue el match. Las que
// necesitaron el subtítulo llevan `subtitleMatches`, con las palabras del
// subtítulo que coincidieron, para resaltarlas en la segunda línea.
CatalogSearch.prototype.FindItems = function (text, node) {
	const query = this.matcher.Prepare(text);
	if (!query.Raw) return [];
	const byName = [];
	const bySubtitle = [];
	const byKeywords = [];
	const byVariables = [];
	const seen = Object.create(null);
	let leaves = null;
	if (node) {
		leaves = this.tree.Leaves(node);
	} else {
		leaves = this.mergeSeriesOfRepeatedItems(this.tree.Leaves(null));
	}
	for (const entry of leaves) {
		const subtitle = this.tree.ItemSubtitle(entry.item, entry.container);
		const match = this.matcher.MatchItem(entry.item, query, subtitle);
		const id = entry.item.Id != null ? entry.item.Id : null;
		if (match && !(id != null && seen[id])) {
			if (id != null) seen[id] = true;
			if (match === CatalogMatcher.MATCH_NAME) {
				byName.push({
					item: entry.item,
					container: entry.container,
					nameMatches: this.matcher.NameMatches(entry.item, query),
					queryWords: query.Words
				});
			} else if (match === CatalogMatcher.MATCH_SUBTITLE) {
				bySubtitle.push({
					item: entry.item,
					container: entry.container,
					nameMatches: this.matcher.NameMatches(entry.item, query),
					subtitleMatches: this.matcher.WordMatches(subtitle, query),
					queryWords: query.Words
				});
			} else if (match === CatalogMatcher.MATCH_VARIABLES) {
				byVariables.push({
					item: entry.item,
					container: entry.container,
					variableMatch: this.matcher.VariableMatch(entry.item, query),
					queryWords: query.Words
				});
			} else {
				byKeywords.push({
					item: entry.item,
					container: entry.container,
					keywordMatch: this.matcher.KeywordMatch(entry.item, query),
					queryWords: query.Words
				});
			}
		}
	}
	return byName.concat(bySubtitle, byKeywords, byVariables);
};

// Ramas bajo `node` (o de todo el catálogo si es null) cuyo nombre coincide
// con el texto (p. ej. "Departamentos" al buscar "departamento"), como
// { branch, parent, depth }. Los agrupadores de mayor jerarquía (menor
// profundidad) van primero.
//
// Cada entry lleva además `nameMatches` (palabras del Name del branch que
// coincidieron con el término) y `queryWords`, para que el panel pueda
// resaltar el título de la rama igual que el de las hojas.
CatalogSearch.prototype.FindBranches = function (text, node) {
	const query = this.matcher.Prepare(text);
	if (!query.Raw) return [];
	const found = [];
	const branches = this.tree.Branches(node);
	for (const entry of branches) {
		if (this.matcher.MatchBranch(entry.branch, query)) {
			found.push({
				branch: entry.branch,
				parent: entry.parent,
				depth: entry.depth,
				nameMatches: this.matcher.NameMatches(entry.branch, query),
				queryWords: query.Words
			});
		}
	}
	return found.sort((a, b) => a.depth - b.depth);
};

// Devuelve las mismas hojas, pero cada indicador repetido en varias categorías
// queda con la unión de sus series. Si la aparición más completa ya las
// contiene todas se la devuelve tal cual; si no, una copia con las series que
// faltan insertadas en orden creciente. No modifica los ítems del árbol.
CatalogSearch.prototype.mergeSeriesOfRepeatedItems = function (leaves) {
	const entriesById = Object.create(null);
	for (const entry of leaves) {
		const id = entry.item.Id;
		if (id != null && Array.isArray(entry.item.Versions)) {
			if (!entriesById[id]) {
				entriesById[id] = [];
			}
			entriesById[id].push(entry);
		}
	}
	const resolvedById = Object.create(null);
	const ret = [];
	for (const entry of leaves) {
		const id = entry.item.Id;
		let resolved = entry;
		if (id != null && entriesById[id] && entriesById[id].length > 1) {
			if (!resolvedById[id]) {
				resolvedById[id] = this.mergeEntries(entriesById[id]);
			}
			resolved = resolvedById[id];
		}
		ret.push(resolved);
	}
	return ret;
};

CatalogSearch.prototype.mergeEntries = function (entries) {
	let base = entries[0];
	for (const entry of entries) {
		if (entry.item.Versions.length > base.item.Versions.length) {
			base = entry;
		}
	}
	const knownVersionIds = new Set(base.item.Versions.map(v => v.Id));
	const missingVersions = [];
	for (const entry of entries) {
		for (const version of entry.item.Versions) {
			if (!knownVersionIds.has(version.Id)) {
				knownVersionIds.add(version.Id);
				missingVersions.push(version);
			}
		}
	}
	if (missingVersions.length === 0) {
		return base;
	}
	const merged = Object.assign({}, base.item);
	merged.Versions = base.item.Versions.concat(missingVersions).sort(compareVersionNames);
	// Sin Subtitle propio, CatalogTree.ItemSubtitle lo recalcula desde Versions.
	delete merged.Subtitle;
	if (merged.Info) {
		if (this.rebuildInfo) {
			merged.Info = this.rebuildInfo(merged, base.container, null);
		} else {
			delete merged.Info;
		}
	}
	return { item: merged, container: base.container };
};

function compareVersionNames(a, b) {
	return String(a.Name).localeCompare(String(b.Name), 'es', { numeric: true });
}
