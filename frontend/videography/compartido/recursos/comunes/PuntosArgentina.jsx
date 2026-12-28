import React from 'react';
import logo from '../identidad/logo_puntos.json';

// progreso de 0 a 1: los puntos aparecen de norte a sur.
export const PuntosArgentina = ({
  alto,
  progreso = 1,
  color = logo.color,
  opacidad = 1,
  radio = logo.radio_sobre_paso,
}) => {
  return (
    <svg
      viewBox={`0 0 ${logo.columnas} ${logo.filas}`}
      style={{height: alto, width: (alto * logo.columnas) / logo.filas, opacity: opacidad, overflow: 'visible'}}
    >
      {logo.puntos.map(([x, y], indice) => {
        const aparicion = Math.min(Math.max(progreso * (logo.filas + 3) - y - (x % 3) * 0.4, 0), 1);
        return <circle key={indice} cx={x + 0.5} cy={y + 0.5} r={radio * aparicion} fill={color} />;
      })}
    </svg>
  );
};
