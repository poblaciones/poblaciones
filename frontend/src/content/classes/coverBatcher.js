// Junta en un solo pedido las carátulas que se necesitan a la vez: sin HTTP/2, cada pedido ocupa una conexión.
// Sin dependencias, para poder probarlo.

const WAIT_MS = 30;
// Tiene que coincidir con el máximo que admite el servidor.
const COVERS_PER_REQUEST = 40;

export function createCoverBatcher(fetchImages, waitMs = WAIT_MS) {
	const loads = new Map();
	let queue = new Map();

	function send() {
		const batch = queue;
		queue = new Map();
		// Con las huellas ordenadas, el mismo conjunto produce la misma dirección.
		const hashes = Array.from(batch.keys()).sort();
		for (let start = 0; start < hashes.length; start += COVERS_PER_REQUEST) {
			request(hashes.slice(start, start + COVERS_PER_REQUEST), batch);
		}
	}

	function request(hashes, batch) {
		fetchImages(hashes).then((images) => {
			for (const hash of hashes) {
				if (images[hash]) {
					batch.get(hash).resolve(images[hash]);
				} else {
					loads.delete(hash);
					batch.get(hash).resolve(null);
				}
			}
		}, (error) => {
			for (const hash of hashes) {
				loads.delete(hash);
				batch.get(hash).reject(error);
			}
		});
	}

	/** Devuelve la imagen, o nulo si el servidor no la tiene. */
	return function load(hash) {
		if (!loads.has(hash)) {
			if (queue.size === 0) {
				setTimeout(send, waitMs);
			}
			loads.set(hash, new Promise((resolve, reject) => {
				queue.set(hash, { resolve: resolve, reject: reject });
			}));
		}
		return loads.get(hash);
	};
}
