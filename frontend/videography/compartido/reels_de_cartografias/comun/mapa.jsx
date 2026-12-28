/**
 * Mapa que persiste entre escenas: silueta de las provincias, puntos reales (graficos.json) y provincias pintadas.
 * Cada escena declara qué muestra y desde qué vista; entre dos escenas con mapa la cámara vuela.
 */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import provincias from '../../recursos/geografia/provincias.json';
import {MapaPuntos, proyectar, volarEntre} from '../../recursos/comunes/MapaPuntos';
import {tramo} from '../../recursos/comunes/identidad';
import {useColor, usePieza} from './nucleo';

const PAIS = {longitud: -63.9, latitud: -38.6};
const VISTAS = {
  izquierda: {...PAIS, x: 270, y: 880, escala: 28},
  derecha: {...PAIS, x: 800, y: 880, escala: 28},
  centro: {...PAIS, x: 540, y: 880, escala: 28.5},
  fondo: {...PAIS, x: 640, y: 960, escala: 50},
  norte: {longitud: -62.5, latitud: -27.6, x: 540, y: 860, escala: 74},
  pampa: {longitud: -61.5, latitud: -34.6, x: 540, y: 860, escala: 78},
  amba: {longitud: -58.55, latitud: -34.68, x: 540, y: 860, escala: 760},
  patagonia: {longitud: -68.6, latitud: -46.5, x: 540, y: 860, escala: 52},
};

export const vistaDe = (vista) => {
  if (typeof vista !== 'string') {
    return {x: 540, y: 860, ...vista};
  }
  if (!(vista in VISTAS)) {
    throw new Error(`La vista «${vista}» no existe: ${Object.keys(VISTAS).join(', ')}.`);
  }
  return VISTAS[vista];
};

const VUELO = 26;
const FUNDIDO = 14;
const BARRIDO = 46;
// Con el mapa ampliado, un velo mantiene legibles la marca, el título y el subtítulo.
const ESCALA_QUE_OCUPA_LA_CABECERA = 40;
const PRESENCIA_DEL_PAIS = {silueta: 1, suave: 0.42};

const contorno = (anillo, vista) => anillo.map((punto) => proyectar(punto, vista).join(',')).join(' ');

/** Mezcla del color con blanco velado según la posición del valor en la serie. */
export const intensidadDe = (valor, valores) => {
  const lista = Object.values(valores);
  const minimo = Math.min(...lista);
  const maximo = Math.max(...lista);
  return 0.16 + 0.84 * ((valor - minimo) / (maximo - minimo));
};

const Provincias = ({vista, mapa, opacidad}) => {
  const color = useColor();
  if (opacidad === 0) {
    return null;
  }
  let destacadas = [];
  if (mapa.destacadas !== undefined) {
    destacadas = mapa.destacadas;
  }
  const relleno = (codigo) => {
    if (mapa.valores !== undefined) {
      return {fill: color(mapa.color), fillOpacity: intensidadDe(mapa.valores[codigo], mapa.valores)};
    }
    if (destacadas.includes(codigo)) {
      return {fill: color(mapa.color), fillOpacity: 0.85};
    }
    return {fill: '#ffffff', fillOpacity: 0.09};
  };
  return (
    <svg width={1080} height={1920} style={{position: 'absolute', opacity: opacidad}}>
      {Object.entries(provincias).map(([codigo, provincia]) =>
        provincia.anillos.map((anillo, indice) => (
          <polygon
            key={`${codigo}-${indice}`}
            points={contorno(anillo, vista)}
            stroke="rgba(190, 232, 245, 0.6)"
            strokeWidth={2}
            strokeLinejoin="round"
            {...relleno(codigo)}
          />
        )),
      )}
    </svg>
  );
};

const Poligonos = ({vista, capas, opacidad}) => {
  const {graficos} = usePieza();
  const color = useColor();
  return (
    <svg width={1080} height={1920} style={{position: 'absolute', opacity: opacidad}}>
      {capas.map((capa) =>
        graficos.poligonos[capa.capa].map((anillo, indice) => (
          <polygon
            key={`${capa.capa}-${indice}`}
            points={contorno(anillo, vista)}
            fill={color(capa.color)}
            fillOpacity={capa.opacidad ?? 0.55}
            stroke={color(capa.borde ?? capa.color)}
            strokeWidth={3}
            strokeLinejoin="round"
          />
        )),
      )}
    </svg>
  );
};

const listaDe = (valor) => {
  if (valor === undefined) {
    return [];
  }
  return valor;
};

const contieneCapa = (mapa, nombre) => listaDe(mapa.capas).some((capa) => capa.capa === nombre);

export const MapaPersistente = ({escenas, indice}) => {
  const cuadro = useCurrentFrame();
  const {graficos} = usePieza();
  const color = useColor();
  const actual = escenas[indice];
  let anterior = null;
  if (indice > 0 && escenas[indice - 1].mapa !== undefined) {
    anterior = escenas[indice - 1].mapa;
  }
  if (actual.mapa === undefined && anterior === null) {
    return null;
  }
  const transcurrido = cuadro - actual.desde;
  const paso = tramo(transcurrido, 0, FUNDIDO);
  const mapa = actual.mapa || anterior;
  let vista = vistaDe(mapa.vista);
  let presencia = 1;
  if (actual.mapa === undefined) {
    presencia = 1 - paso;
  } else if (anterior === null) {
    presencia = paso;
  } else {
    vista = volarEntre(vistaDe(anterior.vista), vista, tramo(transcurrido, 0, VUELO));
  }
  const capas = [];
  if (actual.mapa !== undefined) {
    listaDe(actual.mapa.capas).forEach((capa) => {
      let progreso = 1;
      if (anterior === null || !contieneCapa(anterior, capa.capa)) {
        progreso = Math.min(Math.max((transcurrido - 4) / BARRIDO, 0), 1.1);
      }
      capas.push({puntos: graficos.capas[capa.capa], color: color(capa.color), radio: capa.radio || 4, opacidad: capa.opacidad || 0.95, progreso});
    });
  }
  if (anterior !== null && paso < 1) {
    listaDe(anterior.capas).forEach((capa) => {
      if (actual.mapa === undefined || !contieneCapa(actual.mapa, capa.capa)) {
        capas.push({puntos: graficos.capas[capa.capa], color: color(capa.color), radio: capa.radio || 4, opacidad: 1 - paso, progreso: 1.1});
      }
    });
  }
  let entradaDeProvincias = paso;
  if (anterior === null || actual.mapa === undefined) {
    entradaDeProvincias = 1;
  }
  const presenciaSegun = (unMapa) => {
    if (unMapa.vista === 'fondo') {
      return PRESENCIA_DEL_PAIS.suave;
    }
    return PRESENCIA_DEL_PAIS.silueta;
  };
  let opacidadDelPais = presenciaSegun(mapa);
  if (anterior !== null && actual.mapa !== undefined) {
    opacidadDelPais = presenciaSegun(anterior) * (1 - paso) + opacidadDelPais * paso;
  }
  return (
    <div style={{position: 'absolute', inset: 0, opacity: presencia * opacidadDelPais}}>
      {anterior !== null && actual.mapa !== undefined && paso < 1 && <Provincias vista={vista} mapa={anterior} opacidad={1 - paso} />}
      <Provincias vista={vista} mapa={mapa} opacidad={entradaDeProvincias} />
      {mapa.poligonos !== undefined && <Poligonos vista={vista} capas={mapa.poligonos} opacidad={tramo(transcurrido, 4, 30)} />}
      <MapaPuntos capas={capas} vista={vista} />
      {mapa.vista !== 'fondo' && vista.escala > ESCALA_QUE_OCUPA_LA_CABECERA && (
        <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(180deg, rgba(6,30,42,0.94) 14%, transparent 25%, transparent 66%, rgba(6,30,42,0.8) 76%, rgba(6,30,42,0.55))'}} />
      )}
    </div>
  );
};
