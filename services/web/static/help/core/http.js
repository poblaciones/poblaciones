/** Un error que el servidor redactó para mostrar a quien usa la página. */
export class ServerMessageError extends Error {
	constructor(message) {
		super(message);
		this.name = 'ServerMessageError';
	}
}

/**
 * Los pedidos de la ayuda. Las escrituras llevan la clave que la página recibió del servidor.
 */
export class Http {
	static #MessagePrefix = '[PE-E]:';

	#window;
	#csrfToken;

	constructor(window, csrfToken) {
		this.#window = window;
		this.#csrfToken = csrfToken;
	}

	async GetJson(url) {
		const response = await this.#window.fetch(url, { credentials: 'same-origin' });
		return this.#Read(response);
	}

	async GetText(url) {
		const response = await this.#window.fetch(url, { credentials: 'same-origin' });
		return this.#ReadText(response);
	}

	PostForm(url, fields) {
		return this.#Post(url, new URLSearchParams(fields));
	}

	PostMultipart(url, form) {
		return this.#Post(url, form);
	}

	async #Post(url, body) {
		const response = await this.#window.fetch(url, {
			method: 'POST', body: body, credentials: 'same-origin', headers: { 'X-Help-Csrf': this.#csrfToken },
		});
		return this.#Read(response);
	}

	async #Read(response) {
		return JSON.parse(await this.#ReadText(response));
	}

	async #ReadText(response) {
		const text = await response.text();
		const message = text.trim();
		if (message.startsWith(Http.#MessagePrefix)) {
			throw new ServerMessageError(message.substring(Http.#MessagePrefix.length).trim());
		}
		if (response.ok == false) {
			throw new ServerMessageError('El servidor no pudo completar el pedido (error ' + response.status + ').');
		}
		return message;
	}
}
