import { describe, it, expect } from './_harness.mjs';
import { catalogs, makeManifest, makePackageFile } from './videoPackageFixtures.mjs';
import { changedFields, findByKey, findExistingVideo, hasSameFile, importOrder, longVideoNotice, mergedVideo, pendingFields, readVideoPackage,
	videoFromPackage } from '../classes/videoPackage.js';

const LONG_REFERENCE = { key: 'largo', caption: 'El largo' };

async function importedFrom(manifest) {
	const videoPackage = await readVideoPackage(makePackageFile(manifest));
	return videoFromPackage(videoPackage, catalogs);
}

async function messageOf(promise) {
	try {
		await promise;
	} catch (error) {
		return error.message;
	}
	return null;
}

/** Como queda en el sitio un video importado, según lo devuelve GetVideo. */
function savedFrom(imported, id, overrides) {
	return Object.assign({}, imported, {
		Id: id, TypeId: String(imported.TypeId), TopicIds: imported.TopicIds.map(String), Slug: 'direccion-' + id, Status: 'P', Source: imported.Key + '_gem.mp4',
		File: 'reels/x.mp4', FileBytes: '17', FileVersion: 'abcdef01', LongVideoId: null
	}, overrides);
}

describe('Importación de videos');

it('lee el manifiesto comprimido y deja los archivos como porciones del zip', async () => {
	const videoPackage = await readVideoPackage(makePackageFile(makeManifest('largo', false)));
	expect(videoPackage.manifest.key).toBe('largo');
	expect((await videoPackage.video.text()).includes('ftyp')).toBe(true);
	expect(videoPackage.video.type).toBe('video/mp4');
	expect(videoPackage.socialVideo !== null).toBe(true);
	expect(videoPackage.subtitles.includes('Año')).toBe(true);
});

it('rechaza lo que no es un paquete, otra versión del formato y un tamaño que no coincide', async () => {
	expect((await messageOf(readVideoPackage(new File(['texto'], 'a.zip')))).includes('no es un zip')).toBe(true);
	expect((await messageOf(readVideoPackage(makePackageFile(makeManifest('a', true, { format: 'otro' }))))).includes('no es un paquete')).toBe(true);
	expect((await messageOf(readVideoPackage(makePackageFile(makeManifest('a', true, { format_version: 2 }))))).includes('versión 2')).toBe(true);
	const shorter = makePackageFile(makeManifest('a', true), { 'video_web.mp4': { bytes: Buffer.from('ftyp') } });
	expect((await messageOf(readVideoPackage(shorter))).includes('declara 17')).toBe(true);
});

it('rechaza un video comprimido dentro del zip', async () => {
	const compressed = makePackageFile(makeManifest('a', true), { 'video_web.mp4': { text: '....ftypcontenido' } });
	expect((await messageOf(readVideoPackage(compressed))).includes('sin comprimir')).toBe(true);
});

it('lleva los datos a los campos del sitio, con los temas en su orden', async () => {
	const { video, warnings } = await importedFrom(makeManifest('largo', false));
	expect(video.TypeId).toBe(7);
	expect(video.TopicIds).toEqual([3, 10]);
	expect(video.Sources).toEqual([{ WorkId: 11, BoundaryId: null, Caption: 'Una cartografía' }]);
	expect(video.Chapters).toEqual([{ Second: 0, Caption: 'Inicio' }]);
	expect(warnings).toEqual([]);
});

it('avisa lo que no se puede vincular y los emojis que se quitan, sin interrumpir', async () => {
	const manifest = makeManifest('a', true);
	manifest.video.topic_slugs = ['otro'];
	manifest.video.work_ids = [99];
	manifest.video.boundary_ids = [5];
	manifest.video.summary = 'Resumen 🏘️';
	const { video, warnings } = await importedFrom(manifest);
	expect(warnings.length).toBe(4);
	expect(video.Sources).toEqual([]);
	expect(video.Chapters).toEqual([]);
	expect(video.Summary.includes('🏘')).toBe(false);
});

it('un tipo inexistente detiene la importación', async () => {
	const manifest = makeManifest('a', true);
	manifest.video.type_slug = 'otro';
	expect((await messageOf(importedFrom(manifest))).includes('Tipos de video')).toBe(true);
});

it('reconoce un video por su clave, por el nombre del archivo y por el título, en ese orden', () => {
	const manifest = makeManifest('a', true);
	const byKey = { Id: 1, Key: 'a', Source: 'x.mp4', Caption: 'X' };
	const bySource = { Id: 2, Key: null, Source: 'a_gem.mp4', Caption: 'X' };
	const byCaption = { Id: 3, Key: null, Source: null, Caption: 'Título de a' };
	expect(findExistingVideo([byCaption, bySource, byKey], manifest)).toEqual({ video: byKey, match: 'key' });
	expect(findExistingVideo([byCaption, bySource], manifest)).toEqual({ video: bySource, match: 'source' });
	expect(findExistingVideo([byCaption], manifest)).toEqual({ video: byCaption, match: 'caption' });
	expect(findExistingVideo([], manifest)).toEqual({ video: null, match: null });
	// Un video ya identificado con otra clave es otro, aunque se titule igual.
	expect(findExistingVideo([{ Id: 4, Key: 'b', Source: null, Caption: 'Título de a' }], manifest).match).toBe(null);
});

it('reimportar lo mismo no informa cambios ni vuelve a subir el archivo', async () => {
	const manifest = makeManifest('largo', false);
	const { video } = await importedFrom(manifest);
	const existing = savedFrom(video, 4);
	expect(findExistingVideo([existing], manifest).match).toBe('key');
	expect(changedFields(existing, video)).toEqual([]);
	expect(hasSameFile(existing, manifest.files.web)).toBe(true);
	expect(hasSameFile(Object.assign({}, existing, { FileVersion: '99999999' }), manifest.files.web)).toBe(false);
});

it('al actualizar se reemplazan solo los campos elegidos, y se conservan la dirección y el estado', async () => {
	const { video } = await importedFrom(makeManifest('a', true));
	const existing = savedFrom(video, 4, { Caption: 'Corregido en studio', Summary: 'Anterior' });
	expect(changedFields(existing, video).map((field) => field.property)).toEqual(['Caption', 'Summary']);
	const merged = mergedVideo(existing, video, ['Summary']);
	expect(merged.Caption).toBe('Corregido en studio');
	expect(merged.Summary).toBe('Resumen');
	expect([merged.Id, merged.Slug, merged.Status]).toEqual([4, 'direccion-4', 'P']);
});

it('lo que el paquete no trae se conserva', async () => {
	const { video } = await importedFrom(makeManifest('a', true));
	const existing = savedFrom(video, 4, { YoutubeId: 'abcdefghijk', Subtitles: 'texto' });
	expect(changedFields(existing, video)).toEqual([]);
});

it('un video nuevo se crea en borrador', async () => {
	const { video } = await importedFrom(makeManifest('a', true));
	expect([mergedVideo(null, video, []).Id, mergedVideo(null, video, []).Status]).toEqual([null, 'D']);
});

it('los largos se importan antes que sus cortos', () => {
	const short = { manifest: makeManifest('corto', true, { long_video: LONG_REFERENCE }) };
	const long = { manifest: makeManifest('largo', false, { short_videos: ['corto'] }) };
	expect(importOrder([short, long]).map((item) => item.manifest.key)).toEqual(['largo', 'corto']);
});

it('el corto envía la clave del largo y el largo las de sus cortos, para vincularlos en cualquier orden', async () => {
	const short = await importedFrom(makeManifest('corto', true, { long_video: LONG_REFERENCE }));
	const long = await importedFrom(makeManifest('largo', false, { short_videos: ['corto', { key: 'otro', caption: 'Otro' }] }));
	expect(short.video.LongVideoKey).toBe('largo');
	expect(long.video.ShortVideoKeys).toEqual(['corto', 'otro']);
});

it('avisa si el largo ya está, si viene en la misma importación o si queda pendiente', () => {
	const manifest = makeManifest('corto', true, { long_video: LONG_REFERENCE });
	expect(longVideoNotice(manifest, [{ Key: 'largo', Caption: 'L' }], []).includes('«L»')).toBe(true);
	expect(longVideoNotice(manifest, [], ['largo']).includes('se importa antes')).toBe(true);
	expect(longVideoNotice(manifest, [], []).includes('todavía no está')).toBe(true);
	expect(findByKey([{ Key: null, Source: 'largo.mp4' }], 'largo').Source).toBe('largo.mp4');
});

it('señala los textos sin completar, también los de redes', async () => {
	const manifest = makeManifest('a', true);
	manifest.video.credits = 'Foto: <COMPLETAR>';
	manifest.social.x.text = '<COMPLETAR texto>';
	const { video } = await importedFrom(manifest);
	expect(pendingFields(video).map((field) => field.property)).toEqual(['Credits', 'Social']);
});
