/**
 * Fondos de los reels de cartografías: la trama urbana en el color de la pieza, con la foto de publicación encima.
 * La foto cambia de presencia según la escena: «plena», «media», «tenue», «borrosa», «suave» o «no».
 */
import React from 'react';
import {AbsoluteFill, Img, staticFile, useCurrentFrame} from 'remotion';
import {tramo} from '../../recursos/comunes/identidad';
import {FondoTrama} from '../../recursos/comunes/FondoTrama';

export const DEGRADADOS = {
  petroleo: ['#0a4244', '#195688'],
  noche: ['#061f2b', '#123f63'],
  selva: ['#0a3a2c', '#146a6b'],
  indigo: ['#23295c', '#1a5f8c'],
  laguna: ['#0a4a5e', '#177394'],
  ocaso: ['#43284f', '#1d4f7c'],
};

const PRESENCIAS = {
  plena: {opacidad: 1, filtro: 'saturate(1.05)', velo: 'linear-gradient(180deg, rgba(5,28,38,0.78), rgba(5,28,38,0.3) 26%, rgba(5,28,38,0.34) 58%, rgba(5,28,38,0.86) 82%)'},
  media: {opacidad: 1, filtro: 'saturate(0.9)', velo: 'linear-gradient(180deg, rgba(6,40,52,0.86), rgba(8,56,74,0.66) 40%, rgba(8,44,70,0.88) 85%)'},
  tenue: {opacidad: 0.27, filtro: 'grayscale(0.5) contrast(1.1)', velo: 'none'},
  leve: {opacidad: 0.13, filtro: 'grayscale(0.7)', velo: 'none'},
  // Para imágenes con texto impreso: queda el clima de color, sin letras reconocibles.
  borrosa: {opacidad: 0.42, filtro: 'blur(70px) saturate(1.5) brightness(0.95)', velo: 'linear-gradient(180deg, rgba(5,28,38,0.4), rgba(5,28,38,0.05) 45%, rgba(5,28,38,0.5))'},
  // Para fotos elegidas con carteles legibles: se reconoce el lugar y no se leen las letras.
  suave: {opacidad: 0.34, filtro: 'grayscale(0.35) blur(14px)', velo: 'none'},
  no: {opacidad: 0, filtro: 'none', velo: 'none'},
};

const FUNDIDO = 14;

const Capa = ({imagen, foto, opacidad}) => {
  const cuadro = useCurrentFrame();
  const presencia = PRESENCIAS[foto.presencia];
  if (presencia === undefined) {
    throw new Error(`La presencia de foto «${foto.presencia}» no existe: ${Object.keys(PRESENCIAS).join(', ')}.`);
  }
  if (presencia.opacidad === 0 || opacidad === 0) {
    return null;
  }
  const avance = Math.sin(cuadro / 260);
  return (
    <AbsoluteFill style={{opacity: opacidad}}>
      <AbsoluteFill style={{opacity: presencia.opacidad, overflow: 'hidden'}}>
        <Img
          src={staticFile(imagen)}
          style={{
            width: '100%',
            height: '100%',
            objectFit: 'cover',
            objectPosition: foto.foco,
            transform: `scale(${foto.escala + 0.07 + avance * 0.05})`,
            transformOrigin: foto.foco,
            filter: presencia.filtro,
          }}
        />
      </AbsoluteFill>
      <AbsoluteFill style={{background: presencia.velo}} />
    </AbsoluteFill>
  );
};

/** `escenas` trae la foto de cada una; el paso entre dos presencias o encuadres distintos es un fundido. */
export const FondoDePieza = ({color, imagen, escenas, indice}) => {
  const cuadro = useCurrentFrame();
  const degradado = DEGRADADOS[color];
  if (degradado === undefined) {
    throw new Error(`El color de fondo «${color}» no existe: ${Object.keys(DEGRADADOS).join(', ')}.`);
  }
  const actual = escenas[indice];
  let anterior = actual;
  if (indice > 0) {
    anterior = escenas[indice - 1];
  }
  const cambia = JSON.stringify(anterior.foto) !== JSON.stringify(actual.foto);
  let entrada = 1;
  if (cambia) {
    entrada = tramo(cuadro, actual.desde, actual.desde + FUNDIDO);
  }
  return (
    <AbsoluteFill>
      <FondoTrama colorInicio={degradado[0]} colorFin={degradado[1]} opacidad={0.17} />
      {entrada < 1 && <Capa imagen={imagen} foto={anterior.foto} opacidad={1 - entrada} />}
      <Capa imagen={imagen} foto={actual.foto} opacidad={entrada} />
    </AbsoluteFill>
  );
};
