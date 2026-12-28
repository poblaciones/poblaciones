/**
 * Mapa que persiste entre escenas, dibujado en un lienzo: provincias, contorno del lugar, sus partes y puntos.
 * Cada escena declara qué muestra y desde qué vista; entre dos escenas con mapa, la cámara vuela.
 */
import React, {useLayoutEffect, useRef} from 'react';
import {useCurrentFrame} from 'remotion';
import {tramo} from '../compartido/recursos/comunes/identidad';
import {useColor, usePieza} from '../compartido/reels_de_cartografias/comun/nucleo';
import {proyectar, provincias, vistaDe, volarEntre} from './geografia';

const CUADROS_DE_VUELO = 40;
const CUADROS_DE_FUNDIDO = 14;
const CUADROS_ENTRE_PARTES = 26;
const PRIMERA_PARTE = 8;

const trazar = (lienzo, anillos, vista) => {
  lienzo.beginPath();
  anillos.forEach((anillo) => {
    anillo.forEach((punto, posicion) => {
      const [x, y] = proyectar(punto, vista);
      if (posicion === 0) {
        lienzo.moveTo(x, y);
      } else {
        lienzo.lineTo(x, y);
      }
    });
    lienzo.closePath();
  });
};

const pintar = (lienzo, anillos, vista, {relleno, opacidad, borde, grosor}) => {
  trazar(lienzo, anillos, vista);
  if (relleno !== undefined) {
    lienzo.globalAlpha = opacidad;
    lienzo.fillStyle = relleno;
    lienzo.fill('evenodd');
  }
  if (borde !== undefined) {
    lienzo.globalAlpha = Math.min(opacidad * 1.6, 1);
    lienzo.strokeStyle = borde;
    lienzo.lineWidth = grosor;
    lienzo.lineJoin = 'round';
    lienzo.stroke();
  }
};

const azar = (indice) => {
  const valor = Math.sin(indice * 12.9898 + 4.1414) * 43758.5453;
  return valor - Math.floor(valor);
};

const dibujarProvincias = (lienzo, vista, escena, color, presencia) => {
  Object.entries(provincias).forEach(([codigo, provincia]) => {
    let relleno = '#ffffff';
    let opacidad = 0.17;
    if (escena.valores_de_provincias !== undefined && codigo in escena.valores_de_provincias) {
      relleno = color('a0');
      opacidad = 0.15 + 0.8 * escena.valores_de_provincias[codigo];
    } else if (escena.provincias_destacadas !== undefined && escena.provincias_destacadas.includes(codigo)) {
      opacidad = 0.4;
    }
    pintar(lienzo, provincia.anillos, vista, {relleno, opacidad: opacidad * presencia, borde: 'rgba(190, 232, 245, 0.75)', grosor: 2});
  });
};

const LADO_MINIMO_VISIBLE = 26;

/** Una localidad chica dentro de un municipio extenso no se distinguiría: se marca con un círculo. */
const seVeComoUnPunto = (anillos, vista) => {
  const puntos = anillos.flat().map((punto) => proyectar(punto, vista));
  const horizontales = puntos.map(([x]) => x);
  const verticales = puntos.map(([, y]) => y);
  const ancho = Math.max(...horizontales) - Math.min(...horizontales);
  const alto = Math.max(...verticales) - Math.min(...verticales);
  return Math.max(ancho, alto) < LADO_MINIMO_VISIBLE;
};

const pintarParte = (lienzo, anillos, vista, estilo) => {
  if (!seVeComoUnPunto(anillos, vista)) {
    pintar(lienzo, anillos, vista, estilo);
    return;
  }
  const [x, y] = proyectar(anillos[0][0], vista);
  lienzo.beginPath();
  lienzo.arc(x, y, LADO_MINIMO_VISIBLE / 2, 0, Math.PI * 2);
  lienzo.globalAlpha = estilo.opacidad;
  lienzo.fillStyle = estilo.relleno;
  lienzo.fill();
  lienzo.strokeStyle = estilo.borde;
  lienzo.lineWidth = estilo.grosor;
  lienzo.stroke();
};

const dibujarPartes = (lienzo, vista, escena, graficos, color, transcurrido, presencia) => {
  const escalon = Math.min(CUADROS_ENTRE_PARTES / escena.partes.length, 3);
  escena.partes.forEach((parte, posicion) => {
    const desde = PRIMERA_PARTE + posicion * escalon;
    const aparicion = tramo(transcurrido, desde, desde + 14);
    const anillos = graficos.partes[parte.clave];
    pintarParte(lienzo, anillos, vista, {
      relleno: color(parte.color),
      opacidad: (0.14 + 0.82 * parte.intensidad) * aparicion * presencia,
      borde: 'rgba(255, 255, 255, 0.85)',
      grosor: 2.5,
    });
  });
};

const dibujarPuntos = (lienzo, vista, capa, puntos, color, transcurrido, presencia) => {
  const relleno = color(capa.color);
  puntos.forEach((punto, indice) => {
    const desde = 10 + azar(indice) * 34;
    const aparicion = tramo(transcurrido, desde, desde + 8);
    if (aparicion > 0) {
      const [x, y] = proyectar(punto, vista);
      const destello = 1 + 1.3 * (1 - tramo(transcurrido, desde + 4, desde + 20));
      lienzo.globalAlpha = 0.95 * presencia * aparicion;
      lienzo.beginPath();
      lienzo.arc(x, y, capa.radio * destello, 0, Math.PI * 2);
      lienzo.fillStyle = relleno;
      lienzo.fill();
      lienzo.lineWidth = Math.max(capa.radio * 0.18, 1);
      lienzo.strokeStyle = 'rgba(255, 255, 255, 0.85)';
      lienzo.stroke();
    }
  });
};

const dibujarPulso = (lienzo, vista, centro, cuadro, tono, presencia) => {
  const [x, y] = proyectar(centro, vista);
  const fase = (cuadro % 36) / 36;
  lienzo.globalAlpha = (1 - fase) * presencia;
  lienzo.strokeStyle = tono;
  lienzo.lineWidth = 6;
  lienzo.beginPath();
  lienzo.arc(x, y, 18 + fase * 62, 0, Math.PI * 2);
  lienzo.stroke();
  lienzo.globalAlpha = presencia;
  lienzo.beginPath();
  lienzo.arc(x, y, 17, 0, Math.PI * 2);
  lienzo.fillStyle = tono;
  lienzo.fill();
  lienzo.lineWidth = 5;
  lienzo.strokeStyle = '#ffffff';
  lienzo.stroke();
};

const PRESENCIA_DEL_LUGAR = {relleno: 0.85, tenue: 0.2, contorno: 0};

const dibujarEscena = ({lienzo, vista, escena, guion, color, transcurrido, cuadro, presencia}) => {
  const {mapa, graficos} = guion;
  dibujarProvincias(lienzo, vista, escena, color, presencia);
  if (mapa.marco !== null) {
    pintar(lienzo, mapa.marco, vista, {relleno: '#ffffff', opacidad: 0.2 * presencia, borde: 'rgba(190, 232, 245, 0.75)', grosor: 2});
  }
  if (mapa.vecinos.length > 0 && escena.vista.startsWith('lugar')) {
    mapa.vecinos.forEach((anillos) => {
      pintar(lienzo, anillos, vista, {relleno: '#ffffff', opacidad: 0.05 * presencia, borde: 'rgba(190, 232, 245, 0.55)', grosor: 2});
    });
  }
  pintar(lienzo, mapa.anillos, vista, {
    relleno: color('a0'),
    opacidad: PRESENCIA_DEL_LUGAR[escena.lugar] * presencia,
    borde: '#ffffff',
    grosor: 4,
  });
  if (escena.lugar !== 'relleno') {
    lienzo.globalAlpha = 0.9 * presencia;
    lienzo.stroke();
  }
  if (escena.partes !== undefined) {
    dibujarPartes(lienzo, vista, escena, graficos, color, transcurrido, presencia);
  }
  if (escena.puntos !== undefined) {
    escena.puntos.forEach((capa) => {
      dibujarPuntos(lienzo, vista, capa, graficos.capas[capa.capa], color, transcurrido, presencia);
    });
  }
  if (escena.pulso) {
    dibujarPulso(lienzo, vista, mapa.centro, cuadro, '#f8b500', presencia);
  }
};

export const MapaPersistente = ({escenas, indice}) => {
  const cuadro = useCurrentFrame();
  const referencia = useRef(null);
  const guion = usePieza();
  const color = useColor();
  const actual = escenas[indice];
  let anterior = null;
  if (indice > 0 && escenas[indice - 1].mapa !== undefined) {
    anterior = escenas[indice - 1].mapa;
  }
  const transcurrido = cuadro - actual.desde;

  useLayoutEffect(() => {
    const lienzo = referencia.current.getContext('2d');
    lienzo.clearRect(0, 0, 1080, 1920);
    const fundido = tramo(transcurrido, 0, CUADROS_DE_FUNDIDO);
    const comun = {lienzo, guion, color, cuadro};
    if (actual.mapa === undefined) {
      if (anterior !== null && fundido < 1) {
        dibujarEscena({...comun, vista: vistaDe(anterior.vista, guion.mapa), escena: anterior, transcurrido: 999, presencia: 1 - fundido});
      }
      return;
    }
    const destino = vistaDe(actual.mapa.vista, guion.mapa);
    if (anterior === null) {
      dibujarEscena({...comun, vista: destino, escena: actual.mapa, transcurrido, presencia: fundido});
      return;
    }
    const vista = volarEntre(vistaDe(anterior.vista, guion.mapa), destino, tramo(transcurrido, 0, CUADROS_DE_VUELO));
    if (fundido < 1) {
      dibujarEscena({...comun, vista, escena: anterior, transcurrido: 999, presencia: 1 - fundido});
    }
    dibujarEscena({...comun, vista, escena: actual.mapa, transcurrido, presencia: fundido});
  }, [cuadro, indice]);

  const muestraMapa = actual.mapa !== undefined || (anterior !== null && transcurrido < CUADROS_DE_FUNDIDO);
  let visibilidad = 'hidden';
  if (muestraMapa) {
    visibilidad = 'visible';
  }
  return (
    <>
      <canvas ref={referencia} width={1080} height={1920} style={{position: 'absolute', left: 0, top: 0, visibility: visibilidad}} />
      {muestraMapa && (
        <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(180deg, rgba(6,30,42,0.82) 9%, transparent 24%, transparent 68%, rgba(6,30,42,0.72) 77%, rgba(6,30,42,0.5))'}} />
      )}
    </>
  );
};
