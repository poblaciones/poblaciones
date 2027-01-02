// Bajo el límite de subida por defecto de PHP.
const CHUNK_BYTES = 500000;

/** Sube el archivo por partes y devuelve el identificador con el que lo toma el servicio que sigue. */
export async function uploadInChunks(blob, onProgress) {
	const started = await window.Db.StartUpload();
	for (let offset = 0; offset < blob.size; offset += CHUNK_BYTES) {
		await window.Db.UploadChunk(started.BucketId, offset, blob.slice(offset, offset + CHUNK_BYTES));
		if (onProgress) {
			onProgress(Math.min(1, (offset + CHUNK_BYTES) / blob.size));
		}
	}
	return started.BucketId;
}
