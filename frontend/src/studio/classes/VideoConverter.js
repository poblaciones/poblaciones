/** Ejecuta las tareas de conversión en un worker. La biblioteca de video solo se carga acá. */
export default class VideoConverter {
	constructor() {
		this.worker = new Worker(new URL('../workers/convert.worker.js', import.meta.url));
	}

	probe(file) {
		return this.run({ command: 'probe', file: file });
	}

	convert(file, settings, onProgress) {
		return this.run({ command: 'convert', file: file, settings: settings }, onProgress);
	}

	run(message, onProgress) {
		const worker = this.worker;
		return new Promise(function (resolve, reject) {
			worker.onmessage = function (event) {
				if (event.data.progress !== undefined) {
					onProgress(event.data.progress);
				} else if (event.data.error !== undefined) {
					reject(new Error(event.data.error));
				} else {
					resolve(event.data.result);
				}
			};
			worker.onerror = function (event) {
				reject(new Error(event.message));
			};
			worker.postMessage(message);
		});
	}

	/** Cancela lo que esté en curso descartando el worker. */
	dispose() {
		this.worker.terminate();
	}
}
