/** Locución armada con piezas de voz pregrabadas.
 *  Si a una oración le falta una pieza, queda en silencio con su subtítulo: nunca se dice a medias. */
import tokens from '../compartido/recursos/identidad/tokens.json';

const FRECUENCIA = 24000;
const ANTES_DE_LA_VOZ = 0.3;
const DESPUES_DE_LA_VOZ = 0.5;
const SEGUNDOS_DE_FUNDIDO = 0.005;
const PAUSAS = {',': 0.2, ':': 0.28};
const SIN_PAUSA = 0.01;
// Una pieza que empieza con p, t, c o qu ya trae el silencio de la boca cerrada.
const EMPIEZA_CON_SILENCIO = /^[ptcq]/;
// Igual que en voz/programas/biblioteca.py: el comienzo de la voz se busca a este nivel, en proporción al pico.
const NIVEL_DE_COMIENZO = 0.1;

/** Clave de una pieza en el índice: su texto en minúsculas y «|1» si cierra la oración, o «|0» si después sigue otra. */
const clavesDe = (linea) =>
  linea.tramos.map((tramo, posicion) => {
    let cierre = 0;
    if (posicion === linea.tramos.length - 1) {
      cierre = 1;
    }
    return `${tramo.toLowerCase()}|${cierre}`;
  });

/** Las piezas de las oraciones que se pueden decir completas, según las que «existe» reconoce. */
export const piezasDisponibles = (guion, existe) => [...new Set(guion.lineas.map(clavesDe).filter((claves) => claves.every(existe)).flat())];

const primeraConVoz = (muestras) => {
  let pico = 0;
  for (let posicion = 0; posicion < muestras.length; posicion += 1) {
    pico = Math.max(pico, Math.abs(muestras[posicion]));
  }
  return muestras.findIndex((muestra) => Math.abs(muestra) > pico * NIVEL_DE_COMIENZO);
};

/** Al abrir un mp3, cada navegador agrega un silencio distinto: la pieza se ubica por el momento en que empieza la voz. */
const decodificarPieza = async (decodificador, {audio, segundos, comienzo}) => {
  const muestras = (await decodificador.decodeAudioData(audio)).getChannelData(0);
  const desde = Math.max(primeraConVoz(muestras) - Math.round(comienzo * FRECUENCIA), 0);
  return muestras.subarray(desde, Math.min(desde + Math.round(segundos * FRECUENCIA), muestras.length));
};

/** Pausa que corresponde entre un tramo y el anterior, según el signo que los separa en el texto. */
const pausaAntesDe = (tramo, signo) => {
  if (PAUSAS[signo] !== undefined) {
    return PAUSAS[signo];
  }
  if (EMPIEZA_CON_SILENCIO.test(tramo.toLowerCase())) {
    return 0;
  }
  return SIN_PAUSA;
};

/** Ubica las piezas de una oración una detrás de otra, y sus palabras, para que el subtítulo cambie con la voz. */
const armarOracion = (linea, piezas) => {
  const palabrasDelTexto = [...linea.texto.matchAll(/\S+/g)];
  const texto = linea.texto.toLowerCase();
  const partes = [];
  const palabras = [];
  let recorrido = 0;
  let segundo = 0;
  linea.tramos.forEach((tramo, posicion) => {
    const comienzo = texto.indexOf(tramo.toLowerCase(), recorrido);
    if (posicion > 0) {
      segundo += pausaAntesDe(tramo, texto.slice(recorrido, comienzo).trim());
    }
    recorrido = comienzo + tramo.length;
    partes.push({desde: segundo, muestras: piezas[posicion].muestras});
    piezas[posicion].palabras.forEach((inicio) => {
      palabras.push({caracter: palabrasDelTexto[palabras.length].index, segundo: ANTES_DE_LA_VOZ + segundo + inicio});
    });
    segundo += piezas[posicion].muestras.length / FRECUENCIA;
  });
  return {partes, palabras, duracion: segundo};
};

const duracionEnSilencio = (linea) =>
  Math.max(linea.texto.split(/\s+/).length / tokens.locucion.palabras_por_segundo, linea.minimo);

const copiarConFundido = (destino, muestras, desde) => {
  const fundido = SEGUNDOS_DE_FUNDIDO * FRECUENCIA;
  for (let posicion = 0; posicion < muestras.length; posicion += 1) {
    const borde = Math.min(posicion, muestras.length - 1 - posicion);
    destino[desde + posicion] += muestras[posicion] * Math.min(borde / fundido, 1);
  }
};

/** «grabaciones»: {clave: {audio, segundos, comienzo, palabras}}, solo con las piezas que existan.
 *  Devuelve undefined si no hay ninguna oración completa. */
export const componerLocucion = async (guion, grabaciones) => {
  const necesarias = piezasDisponibles(guion, (clave) => grabaciones[clave] !== undefined);
  if (necesarias.length === 0) {
    return undefined;
  }
  const decodificador = new OfflineAudioContext(1, 1, FRECUENCIA);
  const decodificadas = {};
  // Una pieza puede repetirse en el guion, pero su audio se decodifica una sola vez: hacerlo lo consume.
  await Promise.all(necesarias.map(async (clave) => {
    decodificadas[clave] = {muestras: await decodificarPieza(decodificador, grabaciones[clave]), palabras: grabaciones[clave].palabras};
  }));

  const momentosConVoz = [];
  const partes = [];
  let desde = 0;
  const lineas = guion.lineas.map((linea) => {
    if (!clavesDe(linea).every((clave) => decodificadas[clave] !== undefined)) {
      desde += duracionEnSilencio(linea);
      return {...linea, fin: desde};
    }
    const oracion = armarOracion(linea, clavesDe(linea).map((clave) => decodificadas[clave]));
    const comienzo = desde + ANTES_DE_LA_VOZ;
    oracion.partes.forEach((parte) => partes.push({muestras: parte.muestras, desde: comienzo + parte.desde}));
    momentosConVoz.push({desde: comienzo, hasta: comienzo + oracion.duracion});
    desde += Math.max(ANTES_DE_LA_VOZ + oracion.duracion + DESPUES_DE_LA_VOZ, linea.minimo);
    return {...linea, palabras: oracion.palabras, fin: desde};
  });
  const muestras = new Float32Array(Math.ceil(desde * FRECUENCIA));
  partes.forEach((parte) => copiarConFundido(muestras, parte.muestras, Math.round(parte.desde * FRECUENCIA)));
  return {muestras, frecuencia: FRECUENCIA, lineas, momentosConVoz};
};

const pedir = async (direccion) => {
  const respuesta = await fetch(direccion);
  if (!respuesta.ok) {
    throw new Error(`No se pudo leer ${direccion}.`);
  }
  return respuesta;
};

const indices = {};

/** Busca en la librería de voz (la carpeta «piezas») lo que haya grabado del guion y compone su locución. */
export const cargarLocucion = async (guion, direccion, version) => {
  let direccionDelIndice = `${direccion}indice.json`;
  if (version !== undefined) {
    direccionDelIndice += `?v=${version}`;
  }
  if (indices[direccionDelIndice] === undefined) {
    indices[direccionDelIndice] = pedir(direccionDelIndice).then((respuesta) => respuesta.json());
  }
  const indice = await indices[direccionDelIndice];
  const disponibles = piezasDisponibles(guion, (clave) => indice[clave] !== undefined);
  const pares = await Promise.all(disponibles.map(async (clave) => {
    const audio = await (await pedir(`${direccion}${indice[clave].archivo}`)).arrayBuffer();
    return [clave, {...indice[clave], audio}];
  }));
  return componerLocucion(guion, Object.fromEntries(pares));
};
