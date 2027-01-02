// Interpretación de los zip de producción («NOMBRE_site.zip») y su correspondencia con los videos del sitio.
import { readZipEntries, sliceOfEntry, textOfEntry } from './zipReader';

const FORMAT = 'poblaciones-video';
const FORMAT_VERSION = 1;
const MANIFEST_NAME = 'video.json';
const PENDING_TEXT = /<COMPLETAR[^>]*>/;
// Nombres con los que se cargaron los archivos antes de que existieran las claves.
const SOURCE_SUFFIXES = ['_gem.mp4', '.mp4'];
// Los textos públicos no admiten emojis (PlainText.php los descarta al guardar).
const EMOJIS = /[\u{10000}-\u{10FFFF}]/gu;

export const MATCH_KEY = 'key';
export const MATCH_SOURCE = 'source';
export const MATCH_CAPTION = 'caption';

/** Campos que se comparan al reimportar, en el orden en que se muestran. */
export const FIELDS = [
	{ property: 'Caption', caption: 'Título' },
	{ property: 'TypeId', caption: 'Tipo' },
	{ property: 'Date', caption: 'Fecha' },
	{ property: 'Summary', caption: 'Resumen' },
	{ property: 'Description', caption: 'Descripción' },
	{ property: 'Credits', caption: 'Créditos y referencias' },
	{ property: 'YoutubeId', caption: 'Video en YouTube' },
	{ property: 'TopicIds', caption: 'Temas' },
	{ property: 'Sources', caption: 'Cartografías y delimitaciones' },
	{ property: 'Chapters', caption: 'Capítulos' },
	{ property: 'Social', caption: 'Textos para redes' },
	{ property: 'Subtitles', caption: 'Subtítulos' }
];

function checkFormat(manifest) {
	if (manifest.format !== FORMAT) {
		throw new Error('El zip no es un paquete de video de Poblaciones.');
	}
	if (manifest.format_version !== FORMAT_VERSION) {
		throw new Error('El paquete usa la versión ' + manifest.format_version + ' del formato, y este sitio reconoce la '
			+ FORMAT_VERSION + '.');
	}
	if (!manifest.key) {
		throw new Error('Al paquete le falta la clave del video.');
	}
}

function entryOf(entries, declared) {
	const entry = entries[declared.name];
	if (!entry) {
		throw new Error('Falta «' + declared.name + '» en el zip.');
	}
	if (entry.bytes !== declared.bytes) {
		throw new Error('«' + declared.name + '» tiene ' + entry.bytes + ' bytes y el paquete declara ' + declared.bytes + '.');
	}
	return entry;
}

/** Lee el manifiesto y deja cada archivo como una porción del zip, sin cargarlo en memoria. */
export async function readVideoPackage(file) {
	const entries = await readZipEntries(file);
	if (!entries[MANIFEST_NAME]) {
		throw new Error('El zip no contiene «' + MANIFEST_NAME + '».');
	}
	const manifest = JSON.parse(await textOfEntry(file, entries[MANIFEST_NAME]));
	checkFormat(manifest);

	const files = manifest.files;
	const result = {
		fileName: file.name,
		manifest: manifest,
		video: await sliceOfEntry(file, entryOf(entries, files.web), 'video/mp4'),
		socialVideo: null,
		covers: [await sliceOfEntry(file, entryOf(entries, files.cover), 'image/jpeg')],
		subtitles: null
	};
	for (const cover of files.alternative_covers || []) {
		result.covers.push(await sliceOfEntry(file, entryOf(entries, cover), 'image/jpeg'));
	}
	if (files.social) {
		result.socialVideo = await sliceOfEntry(file, entryOf(entries, files.social), 'video/mp4');
	}
	if (files.subtitles) {
		result.subtitles = await textOfEntry(file, entryOf(entries, files.subtitles));
	}
	return result;
}

/** El video del sitio que corresponde al paquete. Salvo por la clave, la correspondencia debe confirmarse. */
export function findExistingVideo(videos, manifest) {
	const byKey = videos.find((video) => video.Key === manifest.key);
	if (byKey) {
		return { video: byKey, match: MATCH_KEY };
	}
	const withoutKey = videos.filter((video) => !video.Key);
	const bySource = withoutKey.find((video) => video.Source === manifest.source_name);
	if (bySource) {
		return { video: bySource, match: MATCH_SOURCE };
	}
	const byCaption = withoutKey.find((video) => video.Caption === cleanText(manifest.video.caption));
	if (byCaption) {
		return { video: byCaption, match: MATCH_CAPTION };
	}
	return { video: null, match: null };
}

/** Un video por su clave de producción o, si se cargó antes de que existieran, por el nombre de su archivo. */
export function findByKey(videos, key) {
	const byKey = videos.find((video) => video.Key === key);
	if (byKey) {
		return byKey;
	}
	const sources = SOURCE_SUFFIXES.map((suffix) => key + suffix);
	return videos.find((video) => !video.Key && sources.includes(video.Source));
}

function cleanText(text) {
	return (text || '').replace(EMOJIS, '').trim();
}

function topicIdsOf(slugs, topics, warnings) {
	const ids = [];
	for (const slug of slugs || []) {
		const topic = topics.find((item) => item.Slug === slug);
		if (topic) {
			ids.push(Number(topic.Id));
		} else {
			warnings.push('El tema «' + slug + '» no existe en el sitio y no se asigna.');
		}
	}
	return ids;
}

function sourcesOf(video, linkableSources, warnings) {
	const sources = [];
	for (const workId of video.work_ids || []) {
		const work = linkableSources.find((source) => Number(source.WorkId) === Number(workId));
		if (work) {
			sources.push({ WorkId: Number(workId), BoundaryId: null, Caption: work.Caption });
		} else {
			warnings.push('La cartografía ' + workId + ' no existe o es privada, y no se vincula.');
		}
	}
	for (const boundaryId of video.boundary_ids || []) {
		const boundary = linkableSources.find((source) => Number(source.BoundaryId) === Number(boundaryId));
		if (boundary) {
			sources.push({ WorkId: null, BoundaryId: Number(boundaryId), Caption: boundary.Caption });
		} else {
			warnings.push('La delimitación ' + boundaryId + ' no existe o es privada, y no se vincula.');
		}
	}
	return sources;
}

function keyOf(reference) {
	if (typeof reference === 'string') {
		return reference;
	}
	return reference.key;
}

/** Los datos del manifiesto con los nombres de campo de studio, y lo que conviene saber antes de importarlos. */
export function videoFromPackage(videoPackage, catalogs) {
	const manifest = videoPackage.manifest;
	const source = manifest.video;
	const warnings = [];
	const type = catalogs.types.find((item) => item.Slug === source.type_slug);
	if (!type) {
		throw new Error('El tipo «' + source.type_slug + '» no existe. Créelo en «Tipos de video» y vuelva a importar.');
	}
	let chapters = [];
	if (!source.is_vertical) {
		chapters = (source.chapters || []).map((chapter) => ({ Second: chapter.second, Caption: cleanText(chapter.caption) }));
	}
	for (const property of ['caption', 'summary', 'description', 'credits']) {
		if (source[property] && source[property].search(EMOJIS) !== -1) {
			warnings.push('Los emojis de «' + captionOfText(property) + '» se quitan: los textos públicos no los admiten.');
		}
	}
	let longVideoKey = null;
	if (manifest.long_video) {
		longVideoKey = manifest.long_video.key;
	}
	const video = {
		Key: manifest.key,
		LongVideoKey: longVideoKey,
		ShortVideoKeys: (manifest.short_videos || []).map(keyOf),
		Caption: cleanText(source.caption),
		TypeId: Number(type.Id),
		Date: source.date,
		Summary: cleanText(source.summary),
		Description: cleanText(source.description),
		Credits: cleanText(source.credits),
		YoutubeId: source.youtube_id || '',
		TopicIds: topicIdsOf(source.topic_slugs, catalogs.topics, warnings),
		Sources: sourcesOf(source, catalogs.linkableSources, warnings),
		Chapters: chapters,
		Social: manifest.social,
		Subtitles: videoPackage.subtitles
	};
	return { video: video, warnings: warnings };
}

function captionOfText(property) {
	const captions = { caption: 'Título', summary: 'Resumen', description: 'Descripción', credits: 'Créditos y referencias' };
	return captions[property];
}

/** El aviso sobre el video largo de un reel: si ya se puede vincular o queda pendiente. */
export function longVideoNotice(manifest, videos, keysInBatch) {
	if (!manifest.long_video) {
		return '';
	}
	const longVideo = findByKey(videos, manifest.long_video.key);
	if (longVideo) {
		return 'Se vincula con el video largo «' + longVideo.Caption + '».';
	}
	if (keysInBatch.includes(manifest.long_video.key)) {
		return 'Se vincula con el video largo «' + manifest.long_video.caption + '», que se importa antes.';
	}
	return 'El video largo «' + manifest.long_video.caption + '» todavía no está en el sitio: se vincula cuando se lo importe.';
}

// Valor comparable: los datos del servidor llegan con números como texto y con nombres que no se guardan.
function comparable(property, value) {
	if (value === null || value === undefined) {
		return '';
	}
	if (property === 'Sources') {
		return JSON.stringify(value.map((source) => [Number(source.WorkId || 0), Number(source.BoundaryId || 0)]));
	}
	if (property === 'Chapters') {
		return JSON.stringify(value.map((chapter) => [Number(chapter.Second), chapter.Caption]));
	}
	if (property === 'TopicIds') {
		return JSON.stringify(value.map(Number));
	}
	if (property === 'Social') {
		return JSON.stringify(sortedCopy(value));
	}
	return String(value).split('\r\n').join('\n').trim();
}

function sortedCopy(value) {
	if (Array.isArray(value)) {
		return value.map(sortedCopy);
	}
	if (value !== null && typeof value === 'object') {
		const copy = {};
		for (const key of Object.keys(value).sort()) {
			copy[key] = sortedCopy(value[key]);
		}
		return copy;
	}
	return value;
}

function isEmpty(property, value) {
	const text = comparable(property, value);
	return text === '' || text === '[]';
}

/** Campos que cambiarían en un video que ya está. Lo que el paquete no trae se conserva. */
export function changedFields(existing, imported) {
	return FIELDS.filter(function (field) {
		if (isEmpty(field.property, imported[field.property])) {
			return false;
		}
		return comparable(field.property, existing[field.property]) !== comparable(field.property, imported[field.property]);
	});
}

/** Lo que se envía a guardar: sobre un video que ya está, solo los campos elegidos; su dirección y su estado no cambian. */
export function mergedVideo(existing, imported, acceptedProperties) {
	const identity = { Key: imported.Key, LongVideoKey: imported.LongVideoKey, ShortVideoKeys: imported.ShortVideoKeys };
	if (existing === null) {
		return Object.assign({ Id: null, Slug: '', Status: 'D', LongVideoId: null }, imported, identity);
	}
	const result = Object.assign({}, existing, identity);
	for (const property of acceptedProperties) {
		result[property] = imported[property];
	}
	return result;
}

/** Campos que quedaron con marcas de «<COMPLETAR>». */
export function pendingFields(imported) {
	return FIELDS.filter((field) => PENDING_TEXT.test(JSON.stringify(imported[field.property] || '')));
}

/** La huella guardada es el comienzo del SHA-256 (MediaStorage::Version). */
export function hasSameFile(existing, webFile) {
	return existing !== null && Boolean(existing.File) && Number(existing.FileBytes) === webFile.bytes
		&& webFile.sha256.startsWith(existing.FileVersion);
}

export function fileMetadata(manifest) {
	const web = manifest.files.web;
	return {
		Width: web.width,
		Height: web.height,
		DurationSeconds: web.duration_seconds,
		SourceName: manifest.source_name,
		Sha256: web.sha256
	};
}

/** Los largos primero, para que sus cortos ya los encuentren. */
export function importOrder(packages) {
	const longVideos = packages.filter((item) => !item.manifest.video.is_vertical);
	const shortVideos = packages.filter((item) => item.manifest.video.is_vertical);
	return longVideos.concat(shortVideos);
}
