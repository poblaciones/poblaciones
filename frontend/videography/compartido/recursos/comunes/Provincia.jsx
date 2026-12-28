import React from 'react';
import provincias from '../geografia/provincias.json';
import {colores} from './identidad';

const trazado = (anillos, ancho, alto) => {
  const todos = anillos.flat();
  const longitudes = todos.map(([longitud]) => longitud);
  const latitudes = todos.map(([, latitud]) => latitud);
  const norte = Math.max(...latitudes);
  const sur = Math.min(...latitudes);
  const oeste = Math.min(...longitudes);
  const este = Math.max(...longitudes);
  const compresion = Math.cos((((norte + sur) / 2) * Math.PI) / 180);
  const escala = Math.min(ancho / ((este - oeste) * compresion), alto / (norte - sur));
  const margenX = (ancho - (este - oeste) * compresion * escala) / 2;
  const margenY = (alto - (norte - sur) * escala) / 2;
  return anillos
    .map((anillo) => {
      const puntos = anillo.map(([longitud, latitud]) => {
        const x = margenX + (longitud - oeste) * compresion * escala;
        const y = margenY + (norte - latitud) * escala;
        return `${x.toFixed(1)} ${y.toFixed(1)}`;
      });
      return `M${puntos.join('L')}Z`;
    })
    .join('');
};

// Silueta de una provincia por su código INDEC, centrada en la caja pedida.
export const Provincia = ({codigo, ancho, alto, relleno = colores.principal, borde = colores.blanco, grosor = 4}) => (
  <svg width={ancho} height={alto} style={{overflow: 'visible', filter: 'drop-shadow(0 22px 30px rgba(0,0,0,0.45))'}}>
    <path
      d={trazado(provincias[codigo].anillos, ancho, alto)}
      fill={relleno}
      stroke={borde}
      strokeWidth={grosor}
      strokeLinejoin="round"
    />
  </svg>
);
