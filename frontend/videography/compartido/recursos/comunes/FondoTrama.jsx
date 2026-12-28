import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';

const PASO = 118;
const COLUMNAS = 14;
const FILAS = 24;

const azar = (fila, columna, semilla) => {
  const valor = Math.sin(fila * 91.7 + columna * 37.3 + semilla * 17.9) * 24634.6345;
  return valor - Math.floor(valor);
};

const Manzana = ({fila, columna}) => {
  const x = columna * PASO;
  const y = fila * PASO;
  const tipo = azar(fila, columna, 1);
  const ancho = PASO - 16 - azar(fila, columna, 2) * 24;
  const alto = PASO - 16 - azar(fila, columna, 3) * 24;
  if (tipo < 0.08) {
    return <rect x={x} y={y} width={ancho} height={alto} rx={14} fill="#7ed957" opacity={0.7} />;
  }
  if (tipo < 0.14) {
    return <circle cx={x + ancho / 2} cy={y + alto / 2} r={ancho / 3} fill="none" stroke="#f8b500" strokeWidth={5} />;
  }
  return <rect x={x} y={y} width={ancho} height={alto} rx={8} fill="none" stroke="#9fd8ea" strokeWidth={3} />;
};

// Trama urbana abstracta: manzanas, plazas y diagonales que derivan despacio detrás del contenido.
export const FondoTrama = ({colorInicio, colorFin, opacidad = 0.13}) => {
  const cuadro = useCurrentFrame();
  const filas = Array.from({length: FILAS}, (_, indice) => indice);
  const columnas = Array.from({length: COLUMNAS}, (_, indice) => indice);
  const deriva = (cuadro * 0.45) % PASO;
  return (
    <AbsoluteFill style={{background: `linear-gradient(165deg, ${colorInicio}, ${colorFin})`}}>
      <svg width={1080} height={1920} style={{opacity: opacidad}}>
        <g transform={`rotate(13 540 960) translate(${-260 - deriva * 0.4} ${-420 - deriva})`}>
          {filas.map((fila) =>
            columnas.map((columna) => <Manzana key={`${fila}-${columna}`} fila={fila} columna={columna} />),
          )}
          <path d="M0 2300 L1650 200" stroke="#9fd8ea" strokeWidth={22} fill="none" />
          <path d="M0 500 L1650 1900" stroke="#9fd8ea" strokeWidth={14} fill="none" />
        </g>
      </svg>
    </AbsoluteFill>
  );
};
