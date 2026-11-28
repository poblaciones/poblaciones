// Coincidencia de un término de búsqueda contra el nombre, el subtítulo, las palabras clave
// y los nombres de variables de los ítems del catálogo. Las palabras se normalizan una sola
// vez mientras no cambien Name, Keywords ni el subtítulo.

export default CatalogMatcher;

const WORD_SEPARATOR = /[^a-z0-9]+/;

function CatalogMatcher() {
	this.index = new WeakMap();
}

// Resultado de MatchItem: el término se resolvió con el nombre solo (o por
// código exacto) / necesitó el subtítulo / necesitó las palabras clave /
// necesitó los nombres de variables del indicador.
CatalogMatcher.MATCH_NAME = 4;
CatalogMatcher.MATCH_SUBTITLE = 3;
CatalogMatcher.MATCH_KEYWORDS = 2;
CatalogMatcher.MATCH_VARIABLES = 1;

// Comparación insensible a mayúsculas y tildes.
CatalogMatcher.prototype.Normalize = function (text) {
	return String(text).toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
};

CatalogMatcher.prototype.Words = function (text) {
	const parts = this.Normalize(text).split(WORD_SEPARATOR);
	const words = [];
	for (let n = 0; n < parts.length; n++) {
		if (parts[n]) words.push(parts[n]);
	}
	return words;
};

// Término listo para comparar: texto recortado (para el código exacto) y sus
// palabras normalizadas.
CatalogMatcher.prototype.Prepare = function (text) {
	const raw = String(text).trim();
	return { Raw: raw, Words: this.Words(raw) };
};

// Coincide si cada palabra del término es el inicio de alguna palabra de
// `name`, como un AND entre las palabras del término: "niv edu" matchea
// "Nivel educativo" en cualquier orden. "tan" matchea "Tandil" pero no
// "Catamarca": no se busca en mitad de palabra.
CatalogMatcher.prototype.MatchesWordStart = function (name, text) {
	return this.startsAll(this.Words(name), this.Words(text));
};

CatalogMatcher.prototype.MatchBranch = function (branch, query) {
	return this.startsAll(this.Words(branch.Name || ''), query.Words);
};

// 0 si no coincide. Las palabras del término pueden caer en el nombre, el subtítulo
// o las palabras clave: "centro cruz" encuentra «Zona Centro» de «Santa Cruz».
// El código coincide solo si es idéntico al texto escrito.
CatalogMatcher.prototype.MatchItem = function (item, query, subtitle) {
	const code = item.Code != null ? String(item.Code) : '';
	if (code !== '' && code === query.Raw) return CatalogMatcher.MATCH_NAME;
	const entry = this.entryOf(item, subtitle);
	if (this.startsAll(entry.nameWords, query.Words)) return CatalogMatcher.MATCH_NAME;
	if (this.startsAll(entry.titleWords, query.Words)) return CatalogMatcher.MATCH_SUBTITLE;
	if (this.startsAll(entry.allWords, query.Words)) return CatalogMatcher.MATCH_KEYWORDS;
	if (this.startsAll(entry.everyWords, query.Words)) return CatalogMatcher.MATCH_VARIABLES;
	return 0;
};

// Nombres de variables de un indicador, sin repetir entre series y niveles.
CatalogMatcher.prototype.VariableNames = function (item) {
	const names = [];
	const seen = Object.create(null);
	const versions = item.Versions || [];
	for (const version of versions) {
		for (const level of (version.Levels || [])) {
			for (const variable of (level.Variables || [])) {
				const name = String(variable.Name || '').trim();
				if (name && !seen[name]) {
					seen[name] = true;
					names.push(name);
				}
			}
		}
	}
	return names;
};

// Para un match por variables: la variable con más palabras del término (la primera si empatan),
// como { Phrase, Index, Words, TermLen, Marks }, donde Marks son todas las palabras que
// coincidieron. Null si ninguna variable contiene por sí sola una palabra del término.
CatalogMatcher.prototype.VariableMatch = function (item, query) {
	if (!query || !query.Words || !query.Words.length) return null;
	let best = null;
	for (const phrase of this.VariableNames(item)) {
		const rawWords = phrase.split(/[^a-zA-Z0-9áéíóúñüÁÉÍÓÚÑÜ]+/).filter(function (w) { return w.length; });
		const marks = this.marksOf(rawWords, query);
		const covered = new Set(marks.map(function (mark) { return mark.termWord; })).size;
		if (covered > 0 && (!best || covered > best.covered)) {
			best = { covered: covered, Phrase: phrase, Words: rawWords, Marks: marks };
		}
	}
	if (!best) return null;
	return { Phrase: best.Phrase, Index: best.Marks[0].index, Words: best.Words, TermLen: best.Marks[0].termLen, Marks: best.Marks };
};

// Palabras de la frase que empiezan con alguna palabra del término (la más larga si hay varias).
CatalogMatcher.prototype.marksOf = function (rawWords, query) {
	const marks = [];
	for (let i = 0; i < rawWords.length; i++) {
		const normalized = this.Normalize(rawWords[i]);
		let longest = null;
		for (const termWord of query.Words) {
			if (normalized.indexOf(termWord) === 0 && (!longest || termWord.length > longest.length)) {
				longest = termWord;
			}
		}
		if (longest) marks.push({ index: i, termLen: longest.length, termWord: longest });
	}
	return marks;
};

// Cuando el match fue por keywords (MatchItem devolvió MATCH_KEYWORDS),
// localiza la frase de Keywords en la que cayó el match para poder mostrarla
// como anticipo del match. Devuelve { Phrase, Index, Words } o null si no hay
// coincidencia por keyword:
//   · Phrase: la keyword completa tal como figura en el item (p. ej.
//     "villas de emergencia"), recortada de espacios.
//   · Words: la misma frase partida en palabras limpias (alfanuméricas,
//     conservando mayúsculas y acentos), alineadas con la normalización que
//     usa MatchItem para comparar.
//   · Index: posición (0-based) de la palabra matcheada dentro de Words, para
//     poder resaltarla en el snippet.
//
// La búsqueda respeta la misma heurística que MatchItem: cada palabra del
// término debe ser prefijo de alguna palabra de la frase (matches por inicio,
// no por subcadena), y se recorre keyword por keyword (comas) para no mezclar
// frases. Con un término de varias palabras ("vil emerg"), se devuelve la
// primera keyword donde alguna palabra del término matcheó.
CatalogMatcher.prototype.KeywordMatch = function (item, query) {
	if (!query || !query.Words || !query.Words.length) return null;
	const keywords = item.Keywords || '';
	if (!keywords) return null;
	const phrases = keywords.split(',').map(s => s.trim()).filter(function (s) { return s.length; });
	for (const phrase of phrases) {
		// Mismo separador que Words() pero conservando mayúsculas y
		// acentos: así el snippet muestra la frase tal como la envió el
		// backend, y a la vez las palabras normalizadas coinciden con
		// las que MatchItem usó para decidir el match.
		const rawWords = String(phrase).split(/[^a-zA-Z0-9áéíóúñüÁÉÍÓÚÑÜ]+/).filter(function (w) { return w.length; });
		const normWords = rawWords.map(w => this.Normalize(w));
		for (const termWord of query.Words) {
			for (let i = 0; i < normWords.length; i++) {
				if (normWords[i].indexOf(termWord) === 0) {
					return { Phrase: phrase, Index: i, Words: rawWords, TermLen: termWord.length };
				}
			}
		}
	}
	return null;
};

// Palabras del `Name` de un item que coinciden (por inicio, como MatchItem)
// con cada palabra del término. Devuelve una lista de { normalized, termLen }
// (sin duplicados por palabra), donde:
//   · normalized: la palabra del name normalizada (lower + sin diacríticos),
//     para que SearchResultRows pueda comparar contra el token del título.
//   · termLen: largo del término MÁS LARGO del query que matcheó como prefijo
//     de esa palabra. Es la cantidad de chars a resaltar con <strong> dentro
//     del <mark> que envuelve toda la palabra.
//
// Solo se llama cuando MatchItem devolvió MATCH_NAME: en ese caso, cada
// palabra del término es prefijo de alguna palabra del name. El match es
// insensible a mayúsculas y tildes (ver Normalize) pero respeta los límites
// de palabra: "tan" matchea "Tandil" pero no "Catamarca".
//
// termLen se mide en code units UTF-16 del término normalizado. Como la
// normalización (NFD + strip diacríticos) no cambia el largo de los chars
// del español (á->a, ñ->n, etc. son todos 1->1), termLen coincide con el
// largo del prefijo a resaltar en la palabra ORIGINAL del name.
CatalogMatcher.prototype.NameMatches = function (item, query) {
	return this.WordMatches(item.Name || '', query);
};

// Lo mismo que NameMatches para un texto cualquiera (el subtítulo, por ejemplo).
CatalogMatcher.prototype.WordMatches = function (text, query) {
	if (!query || !query.Words || !query.Words.length) return [];
	const nameWords = this.Words(text);
	const found = [];
	const seen = {};
	for (const nameWord of nameWords) {
		let bestLen = 0;
		for (const termWord of query.Words) {
			if (nameWord.indexOf(termWord) === 0 && termWord.length > bestLen) {
				bestLen = termWord.length;
			}
		}
		if (bestLen > 0 && !seen[nameWord]) {
			found.push({ normalized: nameWord, termLen: bestLen });
			seen[nameWord] = true;
		}
	}
	return found;
};

CatalogMatcher.prototype.startsAll = function (words, termWords) {
	if (!termWords.length) return false;
	for (let t = 0; t < termWords.length; t++) {
		let found = false;
		for (let w = 0; w < words.length && !found; w++) {
			found = words[w].indexOf(termWords[t]) === 0;
		}
		if (!found) return false;
	}
	return true;
};

CatalogMatcher.prototype.entryOf = function (item, subtitle) {
	const name = item.Name || '';
	const keywords = item.Keywords || '';
	const sub = subtitle || '';
	let entry = this.index.get(item);
	if (!entry || entry.name !== name || entry.keywords !== keywords || entry.subtitle !== sub) {
		const allText = name + ' ' + sub + ' ' + keywords;
		entry = {
			name: name,
			keywords: keywords,
			subtitle: sub,
			nameWords: this.Words(name),
			titleWords: this.Words(name + ' ' + sub),
			allWords: this.Words(allText),
			everyWords: this.Words(allText + ' ' + this.VariableNames(item).join(' '))
		};
		this.index.set(item, entry);
	}
	return entry;
};
