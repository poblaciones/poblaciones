// Carga del reproductor de videografías, que se compila aparte desde frontend/videography.
import site from './site';
import Api from './Api';
import { createVideographyLoader } from './videographyLoader';
import { createCoverBatcher } from './coverBatcher';

const BASE = '/static/videography/';
// Se cambia al recompilar el reproductor, para que el navegador no use la versión anterior.
const PLAYER_VERSION = 5;
const MUSIC = {
	Motivator: 'motivator.mp3',
	Nonstop: 'nonstop.mp3',
	'Funky Chunk': 'funky_chunk.mp3',
	'Newer Wave': 'newer_wave.mp3',
	'Brightly Fancy': 'brightly_fancy.mp3'
};

const PLAYER_ATTEMPTS = 2;

let loading = null;

/** «server» se indica cuando la página no está en el mismo origen que los archivos. */
export function loadPlayer(server = '') {
	if (loading === null) {
		loading = requestPlayer(server).catch((error) => {
			// Se descarta el intento fallido, para que un pedido posterior vuelva a probar.
			loading = null;
			throw error;
		});
	}
	return loading;
}

// Se esperan los dos archivos: sin la hoja de estilos, las videografías no se ven.
function requestPlayer(server) {
	const style = appendToHead(() => {
		const link = document.createElement('link');
		link.rel = 'stylesheet';
		link.href = server + BASE + 'sintesis.css?v=' + PLAYER_VERSION;
		return link;
	}, PLAYER_ATTEMPTS);
	const script = appendToHead(() => {
		const element = document.createElement('script');
		element.src = server + BASE + 'sintesis.js?v=' + PLAYER_VERSION;
		return element;
	}, PLAYER_ATTEMPTS);
	return Promise.all([style, script]).then(() => {
		window.SintesisDePoblaciones.configurar({ direccion: window.location.origin });
		return window.SintesisDePoblaciones;
	});
}

function appendToHead(createElement, attemptsLeft) {
	return new Promise((resolve, reject) => {
		const element = createElement();
		element.onload = () => resolve();
		element.onerror = () => {
			element.remove();
			if (attemptsLeft > 1) {
				resolve(appendToHead(createElement, attemptsLeft - 1));
			} else {
				reject(new Error('No se pudo cargar el reproductor de videografías.'));
			}
		};
		document.head.appendChild(element);
	});
}

export function musicAddress(name, server = '') {
	if (!MUSIC[name]) {
		return undefined;
	}
	return server + BASE + 'music/' + MUSIC[name];
}

export function voiceFolder() {
	return window.host + site.configuration.MediaUrl.replace(/\/+$/, '') + '/voice/';
}

/** Lo pedido por adelantado queda disponible para cuando se reproduce. */
export const loadVideography = createVideographyLoader({
	loadPlayer: () => loadPlayer(),
	getScript: (placeId, topic, hash) => Api.getVideographyScript(placeId, topic, hash),
	voiceFolder: voiceFolder
});

export const loadCoverImage = createCoverBatcher(
	(hashes) => Api.getCoverImages(hashes).then((result) => result.Images)
);

export function videographyKey(videography) {
	return 'videography/' + videography.PlaceId + '/' + videography.Topic;
}

export function videographyTitle(videography) {
	return videography.titulo.join(' ');
}
