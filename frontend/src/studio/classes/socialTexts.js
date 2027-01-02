// Textos para redes: límites de cada una y páginas de publicación.

export const X_LIMIT = 280;
export const YOUTUBE_TITLE_LIMIT = 100;
export const YOUTUBE_DESCRIPTION_BYTES = 5000;
export const YOUTUBE_TAGS_LIMIT = 500;
export const INSTAGRAM_LIMIT = 2200;

// Reglas de twitter-text (config v3): un enlace vale 23 y un emoji 2, aunque sea una secuencia; los caracteres
// de estos rangos valen 1 y los demás, 2.
const X_LINK_WEIGHT = 23;
const X_EMOJI_WEIGHT = 2;
const X_LIGHT_RANGES = [[0, 4351], [8192, 8205], [8208, 8223], [8242, 8247]];
// Un enlace no incluye la puntuación que lo cierra. También cuentan como enlace las direcciones sin «https://».
const LINK_PATTERN = /https?:\/\/\S*[^\s.,;:!?)\]»"'…]|(?<![\w@.-])(?:[a-z0-9-]+\.)+(?:com|org|net|edu|gob|gov|info|ar|io|be|tv|app|dev|co|me)(?![\w@-])(?:\/(?:\S*[^\s.,;:!?)\]»"'…])?)?/gi;
const EMOJI_PATTERN = /(?:\p{Regional_Indicator}{2}|[0-9#*]\uFE0F?\u20E3|\p{Extended_Pictographic}(?:\uFE0F|\p{Emoji_Modifier})?(?:\u200D\p{Extended_Pictographic}(?:\uFE0F|\p{Emoji_Modifier})?)*)/gu;
// Símbolos de texto que Unicode también clasifica como pictogramas.
const TEXT_SYMBOLS = /^[\u00A9\u00AE\u2122]$/;

function countMatches(text, pattern) {
	const matches = text.match(pattern);
	if (matches === null) {
		return 0;
	}
	return matches.length;
}

function weightOfCharacter(character) {
	const code = character.codePointAt(0);
	const isLight = X_LIGHT_RANGES.some((range) => code >= range[0] && code <= range[1]);
	if (isLight) {
		return 1;
	}
	return 2;
}

/** Largo de un texto en X. */
export function weightedLength(text) {
	const normalized = text.normalize('NFC');
	const links = countMatches(normalized, LINK_PATTERN);
	const withoutLinks = normalized.replace(LINK_PATTERN, '');
	let emojis = 0;
	const plainText = withoutLinks.replace(EMOJI_PATTERN, function (symbol) {
		if (TEXT_SYMBOLS.test(symbol)) {
			return symbol;
		}
		emojis++;
		return '';
	});
	let total = links * X_LINK_WEIGHT + emojis * X_EMOJI_WEIGHT;
	for (const character of plainText) {
		total += weightOfCharacter(character);
	}
	return total;
}

export function byteLength(text) {
	return new TextEncoder().encode(text).length;
}

/** YouTube cuenta las comas que separan las etiquetas y las comillas que agrega a las que tienen espacios. */
export function tagsLength(tags) {
	let total = Math.max(tags.length - 1, 0);
	for (const tag of tags) {
		total += tag.length;
		if (tag.includes(' ')) {
			total += 2;
		}
	}
	return total;
}

export function splitTags(text) {
	return text.split(',').map((tag) => tag.trim()).filter((tag) => tag !== '');
}

function textOf(network, property) {
	if (network && network[property]) {
		return network[property];
	}
	return '';
}

/** El contenido de «social», con todos los campos que se editan aunque no hayan venido. */
export function completeSocial(social) {
	const source = social || {};
	let tags = [];
	if (source.youtube && source.youtube.tags) {
		tags = source.youtube.tags;
	}
	return {
		youtube: { title: textOf(source.youtube, 'title'), description: textOf(source.youtube, 'description'), tags: tags },
		instagram: { text: textOf(source.instagram, 'text') },
		facebook: { text: textOf(source.facebook, 'text') },
		x: { text: textOf(source.x, 'text'), reply: textOf(source.x, 'reply') }
	};
}

export function hasAnyText(social) {
	const texts = [social.youtube.title, social.youtube.description, social.instagram.text, social.facebook.text, social.x.text, social.x.reply];
	return social.youtube.tags.length > 0 || texts.some((text) => text.trim() !== '');
}

export function hasYoutubeTexts(social) {
	return Boolean(social && social.youtube && (social.youtube.title || social.youtube.description));
}

/**
 * Página de publicación de cada red. Solo X documenta cómo recibir el texto (docs.x.com, Web Intent);
 * en las demás se pega después de abrirlas.
 */
export function publishingAddress(network, text) {
	const addresses = {
		youtube: 'https://www.youtube.com/upload',
		instagram: 'https://www.instagram.com/',
		facebook: 'https://www.facebook.com/',
		x: 'https://x.com/intent/tweet?text=' + encodeURIComponent(text)
	};
	return addresses[network];
}
