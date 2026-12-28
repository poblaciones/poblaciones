/** Cámara del mapa: vistas calculadas a partir de la extensión de lo que se quiere mostrar. */
import provincias from '../compartido/recursos/geografia/provincias.json';
import {proyectar, volarEntre} from '../compartido/recursos/comunes/MapaPuntos';

export {proyectar, volarEntre, provincias};

export const CAJA_DEL_MAPA = {x: 540, y: 900, ancho: 900, alto: 860};
const VISTA_DEL_PAIS = {longitud: -63.9, latitud: -38.6, x: 540, y: 900, escala: 27};

export const extensionDe = (anillos) => {
  const extension = {oeste: Infinity, este: -Infinity, sur: Infinity, norte: -Infinity};
  anillos.forEach((anillo) => {
    anillo.forEach(([longitud, latitud]) => {
      extension.oeste = Math.min(extension.oeste, longitud);
      extension.este = Math.max(extension.este, longitud);
      extension.sur = Math.min(extension.sur, latitud);
      extension.norte = Math.max(extension.norte, latitud);
    });
  });
  return extension;
};

export const vistaDeExtension = (extension, caja = CAJA_DEL_MAPA) => {
  const latitud = (extension.norte + extension.sur) / 2;
  const compresion = Math.cos((latitud * Math.PI) / 180);
  const ancho = Math.max((extension.este - extension.oeste) * compresion, 0.002);
  const alto = Math.max(extension.norte - extension.sur, 0.002);
  return {
    longitud: (extension.este + extension.oeste) / 2,
    latitud,
    x: caja.x,
    y: caja.y,
    escala: Math.min(caja.ancho / ancho, caja.alto / alto),
  };
};

/** Vistas que puede pedir una escena: el país, el marco (la provincia o, para un barrio, su ciudad) y el lugar. */
export const vistaDe = (nombre, mapa) => {
  if (nombre === 'pais') {
    return VISTA_DEL_PAIS;
  }
  if (nombre === 'pais_izquierda') {
    return {...VISTA_DEL_PAIS, x: 285, escala: 25};
  }
  const cajas = {
    marco: CAJA_DEL_MAPA,
    lugar: CAJA_DEL_MAPA,
    marco_izquierda: {x: 290, y: 900, ancho: 490, alto: 820},
    lugar_izquierda: {x: 290, y: 880, ancho: 490, alto: 760},
    lugar_arriba: {x: 540, y: 760, ancho: 860, alto: 560},
  };
  const caja = cajas[nombre];
  if (caja === undefined) {
    throw new Error(`La vista «${nombre}» no existe: pais, pais_izquierda, ${Object.keys(cajas).join(', ')}.`);
  }
  if (nombre.startsWith('marco') && mapa.marco !== null) {
    return vistaDeExtension(extensionDe(mapa.marco), caja);
  }
  if (nombre.startsWith('marco')) {
    return vistaDeExtension(extensionDe(anillosDeProvincias(mapa.provincias)), caja);
  }
  return vistaDeExtension(extensionDe(mapa.anillos), caja);
};

// Los anillos muy chicos (islas) alejarían la cámara: la extensión se toma del mayor de cada provincia.
const anillosDeProvincias = (codigos) =>
  codigos.map((codigo) => {
    const ordenados = [...provincias[codigo].anillos].sort((uno, otro) => otro.length - uno.length);
    return ordenados[0];
  });

export const centroDe = (anillos) => {
  const mayor = [...anillos].sort((uno, otro) => superficieDe(otro) - superficieDe(uno))[0];
  const extension = extensionDe([mayor]);
  return [(extension.este + extension.oeste) / 2, (extension.norte + extension.sur) / 2];
};

const superficieDe = (anillo) => {
  let suma = 0;
  anillo.forEach(([x, y], posicion) => {
    const [xSiguiente, ySiguiente] = anillo[(posicion + 1) % anillo.length];
    suma += x * ySiguiente - xSiguiente * y;
  });
  return Math.abs(suma) / 2;
};

/** Trazado SVG de un conjunto de anillos, centrado en una caja. */
export const trazadoEnCaja = (anillos, caja) => {
  const vista = vistaDeExtension(extensionDe(anillos), caja);
  return anillos
    .map((anillo) => `M${anillo.map((punto) => proyectar(punto, vista).map((valor) => valor.toFixed(1)).join(' ')).join('L')}Z`)
    .join('');
};
