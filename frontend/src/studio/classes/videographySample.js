// Guion inventado con el que se muestra cada estilo, sin depender de los datos calculados.

const FRAMES_OF_SAMPLE = 100;

const OUTLINE = [[[-66.2, -31.2], [-64.9, -30.9], [-63.8, -31.7], [-64.1, -33.0], [-65.0, -33.6], [-66.0, -33.1], [-66.5, -32.1], [-66.2, -31.2]]];

const DEFAULT_STYLE = { color: 'petroleo', titulos: 'placa', paleta: 'celeste_verde', musica: 'Motivator' };

const COUNTRY_MAP = { vista: 'pais', lugar: 'relleno' };

const PALETTE_COLUMNS = { tipo: 'columnas', items: [{ rotulo: 'A', valor: 40 }, { rotulo: 'B', valor: 72 }, { rotulo: 'C', valor: 55 }] };

function sceneFor(kind) {
	if (kind === 'titulos') {
		return { bloques: [], titulo: 'Población' };
	}
	if (kind === 'paleta') {
		return { bloques: [PALETTE_COLUMNS] };
	}
	return { bloques: [] };
}

/** El guion y el cuadro que muestran la opción «key» de la clase de estilo «kind». */
export function sampleOfStyle(kind, key) {
	const style = Object.assign({}, DEFAULT_STYLE);
	let cover = 'contorno';
	let sceneName = 'muestra';
	if (kind === 'portada') {
		cover = key;
		sceneName = 'portada';
	} else {
		style[kind] = key;
	}
	const scenes = {};
	if (sceneName !== 'portada') {
		scenes[sceneName] = sceneFor(kind);
	} else if (cover === 'mapa') {
		scenes[sceneName] = { bloques: [], mapa: COUNTRY_MAP };
	}
	const script = {
		id: 'muestra',
		lugar: { nombre: 'Nombre del lugar', contexto: '' },
		volanta: 'Nombre del lugar',
		titulo: ['Título de', 'muestra'],
		portada: { variante: cover, iconos: ['users', 'briefcase', 'graduation-cap', 'heart-pulse', 'map-pin'] },
		estilo: style,
		mapa: { anillos: OUTLINE, vecinos: [], marco: null, centro: [-65.1, -32.2] },
		lineas: [{ escena: sceneName, texto: '', minimo: 4 }],
		escenas: scenes,
		graficos: {}
	};
	return { script: script, frame: FRAMES_OF_SAMPLE };
}
