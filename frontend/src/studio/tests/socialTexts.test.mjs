import { describe, it, expect } from './_harness.mjs';
import { byteLength, completeSocial, hasAnyText, publishingAddress, splitTags, tagsLength, weightedLength } from '../classes/socialTexts.js';
import { replaceLinkMarks } from '../classes/linkMarks.js';
import { youtubeTexts } from '../classes/youtube.js';

const SITE = 'https://example.org';
const VIDEO = { Slug: 'corto', Caption: 'Corto', Description: 'Texto', Credits: 'Música', Chapters: [], Status: 'D', Social: null };
const LONG_VIDEO = { Slug: 'largo', Status: 'P' };

describe('Textos para redes');

// Valores obtenidos con twitter-text 3.1.0.
it('cuenta los caracteres como X', () => {
	expect(weightedLength('Hola')).toBe(4);
	expect(weightedLength('Ver https://example.org/content/video/un-video-con-nombre-largo.')).toBe(28);
	expect(weightedLength('🇦🇷 Argentina 👩‍👩‍👧‍👦 👍🏽')).toBe(18);
	expect(weightedLength('«Comillas» — guion … €50 ™ © ½')).toBe(33);
	expect(weightedLength('1️⃣ uno ✅ dos ➡️ tres ☀ sol')).toBe(28);
	expect(weightedLength('日本語')).toBe(6);
	expect(weightedLength('Ver poblaciones.org, y www.conicet.gov.ar/algo.')).toBe(55);
	expect(weightedLength('correo a@b.com fin')).toBe(18);
});

it('mide la descripción en bytes y las etiquetas con sus comas y comillas', () => {
	expect(byteLength('año')).toBe(4);
	expect(tagsLength(['uno', 'dos tres'])).toBe(14);
	expect(tagsLength([])).toBe(0);
	expect(splitTags(' uno, dos tres ,,')).toEqual(['uno', 'dos tres']);
});

it('reemplaza las marcas de enlace y omite el renglón del video largo si no está publicado', () => {
	const text = 'Uno {enlace_video}\n\nCompleto: {enlace_video_largo}\n\nFin';
	expect(replaceLinkMarks(text, 'A', 'B')).toBe('Uno A\n\nCompleto: B\n\nFin');
	expect(replaceLinkMarks(text, 'A', null)).toBe('Uno A\n\nFin');
});

it('completa los campos que faltan y distingue si hay algún texto', () => {
	expect(completeSocial(null).x).toEqual({ text: '', reply: '' });
	expect(hasAnyText(completeSocial(null))).toBe(false);
	expect(hasAnyText(completeSocial({ facebook: { text: 'a' } }))).toBe(true);
});

it('solo la dirección de X lleva el texto', () => {
	expect(publishingAddress('x', 'a b&c')).toBe('https://x.com/intent/tweet?text=a%20b%26c');
	expect(publishingAddress('facebook', 'a')).toBe('https://www.facebook.com/');
});

it('para YouTube usa los textos importados y agrega solo los enlaces que faltan', () => {
	const social = completeSocial({ youtube: { title: 'Título', description: 'Con créditos', tags: ['Uno'] } });
	const texts = youtubeTexts(Object.assign({}, VIDEO, { Social: social }), ['Salud'], [], LONG_VIDEO, SITE);
	expect(texts.title).toBe('Título');
	expect(texts.tags).toEqual(['Uno']);
	expect(texts.description).toBe('Con créditos\n\nVer en Poblaciones: https://example.org/content/video/corto\n\n'
		+ 'Versión completa: https://example.org/content/video/largo');
});

it('no repite un enlace que ya está en la descripción importada', () => {
	const social = completeSocial({ youtube: { title: 'T', description: 'Ver {enlace_video}\nLargo: {enlace_video_largo}', tags: [] } });
	const texts = youtubeTexts(Object.assign({}, VIDEO, { Social: social }), [], [], { Slug: 'largo', Status: 'D' }, SITE);
	expect(texts.description).toBe('Ver https://example.org/content/video/corto');
});

it('sin textos importados arma la descripción como hasta ahora', () => {
	const texts = youtubeTexts(VIDEO, ['Salud'], [], undefined, SITE);
	expect(texts.tags).toEqual(['Poblaciones', 'Salud']);
	expect(texts.description.startsWith('Poblaciones: https://example.org')).toBe(true);
});
