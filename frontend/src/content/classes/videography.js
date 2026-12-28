// Carga del reproductor de videografías, que se compila aparte desde frontend/videography.
import site from './site';

const BASE = '/static/videography/';
// Se cambia al recompilar el reproductor, para que el navegador no use la versión anterior.
const PLAYER_VERSION = 2;
const MUSIC = {
	Motivator: 'motivator.mp3',
	Nonstop: 'nonstop.mp3',
	'Funky Chunk': 'funky_chunk.mp3',
	'Newer Wave': 'newer_wave.mp3',
	'Brightly Fancy': 'brightly_fancy.mp3'
};

let loading = null;

/** «server» se indica cuando la página no está en el mismo origen que los archivos. */
export function loadPlayer(server = '') {
	if (loading === null) {
		loading = new Promise((resolve, reject) => {
			const style = document.createElement('link');
			style.rel = 'stylesheet';
			style.href = server + BASE + 'sintesis.css?v=' + PLAYER_VERSION;
			document.head.appendChild(style);
			const script = document.createElement('script');
			script.src = server + BASE + 'sintesis.js?v=' + PLAYER_VERSION;
			script.onload = () => {
				window.SintesisDePoblaciones.configurar({ direccion: window.location.origin });
				resolve(window.SintesisDePoblaciones);
			};
			script.onerror = () => reject(new Error('No se pudo cargar el reproductor de videografías.'));
			document.head.appendChild(script);
		});
	}
	return loading;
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

export function videographyKey(videography) {
	return 'videography/' + videography.PlaceId + '/' + videography.Topic;
}

export function videographyTitle(videography) {
	return videography.titulo.join(' ');
}
