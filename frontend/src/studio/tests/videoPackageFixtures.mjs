// Arma zips mínimos con el formato de producción: los archivos sin comprimir y los textos con deflate.
import { deflateRawSync } from 'node:zlib';

const STORED = 0;
const DEFLATED = 8;

function localHeader(name, method, compressedBytes, bytes) {
	const header = Buffer.alloc(30);
	header.writeUInt32LE(0x04034b50, 0);
	header.writeUInt16LE(method, 8);
	header.writeUInt32LE(compressedBytes, 18);
	header.writeUInt32LE(bytes, 22);
	header.writeUInt16LE(name.length, 26);
	return header;
}

function directoryEntry(name, method, compressedBytes, bytes, offset) {
	const entry = Buffer.alloc(46);
	entry.writeUInt32LE(0x02014b50, 0);
	entry.writeUInt16LE(method, 10);
	entry.writeUInt32LE(compressedBytes, 20);
	entry.writeUInt32LE(bytes, 24);
	entry.writeUInt16LE(name.length, 28);
	entry.writeUInt32LE(offset, 42);
	return entry;
}

/** files: nombre => { text } (comprimido) o { bytes } (sin comprimir). */
export function makeZip(zipName, files) {
	const parts = [];
	const directory = [];
	let offset = 0;
	for (const [fileName, content] of Object.entries(files)) {
		const name = Buffer.from(fileName);
		let method = STORED;
		let original = content.bytes;
		let data = content.bytes;
		if (content.text !== undefined) {
			method = DEFLATED;
			original = Buffer.from(content.text);
			data = deflateRawSync(original);
		}
		parts.push(localHeader(name, method, data.length, original.length), name, data);
		directory.push(directoryEntry(name, method, data.length, original.length, offset), name);
		offset += 30 + name.length + data.length;
	}
	const directoryBytes = Buffer.concat(directory);
	const end = Buffer.alloc(22);
	end.writeUInt32LE(0x06054b50, 0);
	end.writeUInt16LE(Object.keys(files).length, 10);
	end.writeUInt32LE(directoryBytes.length, 12);
	end.writeUInt32LE(offset, 16);
	return new File([...parts, directoryBytes, end], zipName);
}

const VIDEO = Buffer.from('....ftypcontenido');
const COVER = Buffer.from('imagen');
const SUBTITLES = '1\n00:00:00,000 --> 00:00:02,000\nAño\n';

export function makeManifest(key, isVertical, overrides) {
	const files = {
		web: { name: 'video_web.mp4', bytes: VIDEO.length, sha256: 'abcdef0123', width: 720, height: 1280, duration_seconds: 57.1 },
		social: { name: 'video_redes.mp4', bytes: VIDEO.length, sha256: 'abcdef0123' },
		cover: { name: 'caratula.jpg', bytes: COVER.length, sha256: '00' },
		alternative_covers: [],
		subtitles: null
	};
	if (!isVertical) {
		files.subtitles = { name: 'subtitulos.srt', bytes: Buffer.byteLength(SUBTITLES), sha256: '00' };
	}
	return Object.assign({
		format: 'poblaciones-video', format_version: 1, key: key, source_name: key + '_gem.mp4',
		video: {
			caption: 'Título de ' + key, type_slug: 'cartografias', topic_slugs: ['salud', 'habitat'], date: '2027-01-02', summary: 'Resumen',
			description: 'Descripción', credits: 'Música: uno', work_ids: [11], boundary_ids: [], chapters: [{ second: 0, caption: 'Inicio' }],
			is_vertical: isVertical, youtube_id: null
		},
		long_video: null, short_videos: [],
		social: { youtube: { title: 'T', description: 'D', tags: ['Uno'] }, x: { text: '{enlace_video}', reply: 'créditos' } },
		files: files
	}, overrides);
}

export function makePackageFile(manifest, overrides) {
	const files = {
		'video.json': { text: JSON.stringify(manifest) },
		'video_web.mp4': { bytes: VIDEO },
		'video_redes.mp4': { bytes: VIDEO },
		'caratula.jpg': { bytes: COVER },
		'subtitulos.srt': { text: SUBTITLES }
	};
	return makeZip(manifest.key + '_site.zip', Object.assign(files, overrides));
}

export const catalogs = {
	types: [{ Id: 7, Slug: 'cartografias' }],
	topics: [{ Id: 10, Slug: 'habitat' }, { Id: 3, Slug: 'salud' }],
	linkableSources: [{ WorkId: 11, Caption: 'Una cartografía' }]
};
