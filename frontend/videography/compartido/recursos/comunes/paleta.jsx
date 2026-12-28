/**
 * Paleta de los gráficos de un reel: una por video, tomada de un conjunto predefinido (identidad/tokens.json).
 * El guion la elige con «paleta»; sin ella se asigna una según el nombre de la pieza, para que los videos varíen.
 * Solo colorea figuras, barras, marcas y dibujos: los textos conservan el amarillo y el celeste del proyecto.
 */
import React, {createContext, useContext} from 'react';
import tokens from '../identidad/tokens.json';

const {tonos, paletas} = tokens.paletas_de_graficos;
const NOMBRES = Object.keys(paletas);

const PaletaContext = createContext(null);

const sumaDeCaracteres = (texto) => {
  let suma = 0;
  for (let posicion = 0; posicion < texto.length; posicion += 1) {
    suma += texto.charCodeAt(posicion) * (posicion + 1);
  }
  return suma;
};

export const paletaDeLaPieza = (nombre, id) => {
  let elegida = nombre;
  if (elegida === undefined) {
    elegida = NOMBRES[sumaDeCaracteres(id) % NOMBRES.length];
  }
  if (!(elegida in paletas)) {
    throw new Error(`La paleta «${elegida}» no existe. Las disponibles son: ${NOMBRES.join(', ')}.`);
  }
  return paletas[elegida].map((tono) => tonos[tono]);
};

export const ConPaleta = ({paleta, children}) => (
  <PaletaContext.Provider value={paleta}>{children}</PaletaContext.Provider>
);

/** El color `numero` de la paleta del video: 0 es el principal, 1 el secundario y 2 el de apoyo. */
export const useAcento = (numero) => {
  const paleta = useContext(PaletaContext);
  if (paleta === null) {
    throw new Error('useAcento se usa dentro de una pieza que declara su paleta (raizDeDato).');
  }
  return paleta[numero];
};
