/**
 * Fondo de una síntesis: la trama urbana de los reels, en el color de la pieza, y la silueta del lugar como marca de agua.
 * La trama se dibuja una sola vez y se desplaza por transformación, para que la reproducción sea fluida en un teléfono.
 */
import React, {memo} from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {DEGRADADOS} from '../compartido/reels_de_cartografias/comun/fondos';
import {trazadoEnCaja} from './geografia';

const PASO = 118;
const COLUMNAS = 15;
const FILAS = 26;

const azar = (fila, columna, semilla) => {
  const valor = Math.sin(fila * 91.7 + columna * 37.3 + semilla * 17.9) * 24634.6345;
  return valor - Math.floor(valor);
};

const manzana = (fila, columna) => {
  const x = columna * PASO;
  const y = fila * PASO;
  const tipo = azar(fila, columna, 1);
  const ancho = PASO - 16 - azar(fila, columna, 2) * 24;
  const alto = PASO - 16 - azar(fila, columna, 3) * 24;
  const clave = `${fila}-${columna}`;
  if (tipo < 0.08) {
    return <rect key={clave} x={x} y={y} width={ancho} height={alto} rx={14} fill="#7ed957" opacity={0.7} />;
  }
  if (tipo < 0.14) {
    return <circle key={clave} cx={x + ancho / 2} cy={y + alto / 2} r={ancho / 3} fill="none" stroke="#f8b500" strokeWidth={5} />;
  }
  return <rect key={clave} x={x} y={y} width={ancho} height={alto} rx={8} fill="none" stroke="#9fd8ea" strokeWidth={3} />;
};

const Trama = memo(() => {
  const manzanas = [];
  for (let fila = 0; fila < FILAS; fila += 1) {
    for (let columna = 0; columna < COLUMNAS; columna += 1) {
      manzanas.push(manzana(fila, columna));
    }
  }
  return (
    <svg width={COLUMNAS * PASO} height={FILAS * PASO} style={{position: 'absolute', left: -340, top: -480, transform: 'rotate(13deg)', opacity: 0.17}}>
      {manzanas}
      <path d="M0 2300 L1770 200" stroke="#9fd8ea" strokeWidth={22} fill="none" />
      <path d="M0 500 L1770 1900" stroke="#9fd8ea" strokeWidth={14} fill="none" />
    </svg>
  );
});

const CAJA_DE_LA_SILUETA = {x: 620, y: 1010, ancho: 1500, alto: 1650};

const Silueta = memo(({trazado}) => (
  <svg width={1080} height={1920} style={{position: 'absolute', overflow: 'visible'}}>
    <path d={trazado} fill="rgba(255,255,255,0.055)" stroke="rgba(255,255,255,0.16)" strokeWidth={5} strokeLinejoin="round" />
  </svg>
));

export const trazadoDeFondo = (anillos) => trazadoEnCaja(anillos, CAJA_DE_LA_SILUETA);

export const FondoDeSintesis = ({color, trazado}) => {
  const cuadro = useCurrentFrame();
  const degradado = DEGRADADOS[color];
  if (degradado === undefined) {
    throw new Error(`El color de fondo «${color}» no existe: ${Object.keys(DEGRADADOS).join(', ')}.`);
  }
  const deriva = cuadro * 0.11;
  const avance = Math.sin(cuadro / 340);
  return (
    <AbsoluteFill style={{background: `linear-gradient(165deg, ${degradado[0]}, ${degradado[1]})`, overflow: 'hidden'}}>
      <div style={{position: 'absolute', inset: 0, transform: `translate(${-deriva * 0.4}px, ${-deriva}px)`, willChange: 'transform'}}>
        <Trama />
      </div>
      <div style={{position: 'absolute', inset: 0, transform: `translate(${avance * 26}px, ${avance * -18}px) scale(${1.02 + avance * 0.03})`, willChange: 'transform'}}>
        <Silueta trazado={trazado} />
      </div>
    </AbsoluteFill>
  );
};
