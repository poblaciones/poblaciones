/**
 * Los videos cortos se componen en un único formato, 9:16 (1080 x 1920): historias y reels.
 * <Encuadre> y <AlPie> envuelven el contenido en una lámina del alto del video; se conservan
 * para que las escenas ya escritas sigan compilando.
 */
import React from 'react';
import {AbsoluteFill} from 'remotion';

export const ALTO_DE_DISENO = 1920;

// Con un solo formato no desplazan nada; se conservan porque las escenas ya escritas los importan.
export const SUBIDA_EN_PUBLICACION = 0;
export const useEsPublicacion = () => false;
export const useDesplazamiento = () => 0;

const Lamina = ({children}) => (
  <div style={{position: 'absolute', left: 0, top: 0, width: '100%', height: ALTO_DE_DISENO}}>{children}</div>
);

export const Encuadre = ({children}) => (
  <AbsoluteFill>
    <Lamina>{children}</Lamina>
  </AbsoluteFill>
);

export const AlPie = Lamina;

/** Altura del subtítulo de una línea del guion. */
export const useAlturaDeSubtitulo = (linea) => linea.subtituloY;
