// Lectura de un zip por partes: solo se cargan en memoria el directorio y los textos. Los videos se recortan del archivo.

const END_SIGNATURE = 0x06054b50;
const ENTRY_SIGNATURE = 0x02014b50;
const END_BYTES = 22;
const MAXIMUM_COMMENT_BYTES = 65535;
const ENTRY_BYTES = 46;
const LOCAL_HEADER_BYTES = 30;
const STORED = 0;
const DEFLATED = 8;
// Valor que indica que el dato está en la extensión zip64, para archivos de más de 4 GB.
const ZIP64_MARK = 0xffffffff;

async function viewOf(blob) {
	return new DataView(await blob.arrayBuffer());
}

function findEnd(view) {
	for (let position = view.byteLength - END_BYTES; position >= 0; position--) {
		if (view.getUint32(position, true) === END_SIGNATURE) {
			return position;
		}
	}
	throw new Error('El archivo no es un zip o está incompleto.');
}

function parseEntry(view, position) {
	if (view.getUint32(position, true) !== ENTRY_SIGNATURE) {
		throw new Error('El directorio del zip está dañado.');
	}
	const nameBytes = view.getUint16(position + 28, true);
	const extraBytes = view.getUint16(position + 30, true);
	const commentBytes = view.getUint16(position + 32, true);
	const name = new Uint8Array(view.buffer, position + ENTRY_BYTES, nameBytes);
	return {
		name: new TextDecoder().decode(name),
		method: view.getUint16(position + 10, true),
		compressedBytes: view.getUint32(position + 20, true),
		bytes: view.getUint32(position + 24, true),
		offset: view.getUint32(position + 42, true),
		nextPosition: position + ENTRY_BYTES + nameBytes + extraBytes + commentBytes
	};
}

/** Las entradas del zip, por nombre. */
export async function readZipEntries(file) {
	const tailStart = Math.max(0, file.size - END_BYTES - MAXIMUM_COMMENT_BYTES);
	const tail = await viewOf(file.slice(tailStart));
	const end = findEnd(tail);
	const count = tail.getUint16(end + 10, true);
	const directoryBytes = tail.getUint32(end + 12, true);
	const directoryOffset = tail.getUint32(end + 16, true);
	if (directoryOffset === ZIP64_MARK) {
		throw new Error('El zip supera los 4 GB, que es el máximo que se puede importar.');
	}
	const directory = await viewOf(file.slice(directoryOffset, directoryOffset + directoryBytes));
	const entries = {};
	let position = 0;
	for (let index = 0; index < count; index++) {
		const entry = parseEntry(directory, position);
		entries[entry.name] = entry;
		position = entry.nextPosition;
	}
	return entries;
}

async function dataOf(file, entry, type) {
	const header = await viewOf(file.slice(entry.offset, entry.offset + LOCAL_HEADER_BYTES));
	const start = entry.offset + LOCAL_HEADER_BYTES + header.getUint16(26, true) + header.getUint16(28, true);
	return file.slice(start, start + entry.compressedBytes, type);
}

/** Una entrada guardada sin comprimir, como porción del archivo original. */
export async function sliceOfEntry(file, entry, type) {
	if (entry.method !== STORED) {
		throw new Error('«' + entry.name + '» está comprimido dentro del zip, y tiene que estar sin comprimir.');
	}
	return dataOf(file, entry, type);
}

export async function textOfEntry(file, entry) {
	const data = await dataOf(file, entry, '');
	if (entry.method === STORED) {
		return data.text();
	}
	if (entry.method !== DEFLATED) {
		throw new Error('«' + entry.name + '» usa una compresión que no se reconoce.');
	}
	const stream = data.stream().pipeThrough(new DecompressionStream('deflate-raw'));
	return new Response(stream).text();
}
