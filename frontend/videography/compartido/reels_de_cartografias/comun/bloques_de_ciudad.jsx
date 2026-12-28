/** Dibujos esquemáticos de la ciudad: manzanas clasificadas, mancha urbana que se une y camino entre dos lugares. */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import {Forma, colores, tramo} from '../../recursos/comunes/identidad';
import {Entra, Icono, IconoEnCirculo, PANEL_OSCURO, TINTA, colorEnOrden, useColor, useMomentos} from './nucleo';

const SOMBRA = '0 3px 14px rgba(0,0,0,0.65)';

const azar = (indice, semilla) => {
  const valor = Math.sin(indice * 91.3 + semilla * 47.7) * 24634.6345;
  return valor - Math.floor(valor);
};

const COLUMNAS = 8;
const FILAS = 7;
const PASO = 128;

/** Clase de una manzana: zonas contiguas del mismo color, con bordes irregulares. */
const claseDe = (columna, fila, cantidad, semilla) => {
  const relieve = Math.sin(columna * 0.75 + semilla) + Math.cos(fila * 0.9 + semilla * 1.7) + azar(columna * 13 + fila, semilla) * 0.7;
  const normalizado = (relieve + 2) / 4.7;
  return Math.min(Math.max(Math.floor(normalizado * cantidad), 0), cantidad - 1);
};

/**
 * Plano de manzanas que se colorean según una clasificación. Con «centro», los colores se propagan desde un lugar
 * hacia las manzanas cercanas. Es un esquema: no representa una ciudad concreta.
 */
export const Manzanas = ({clases, centro, semilla = 2, y = 450, rotulo}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const manzanas = [];
  for (let fila = 0; fila < FILAS; fila += 1) {
    for (let columna = 0; columna < COLUMNAS; columna += 1) {
      const distancia = Math.hypot(columna - 3.5, fila - 3);
      let retraso = 6 + (columna + fila) * 2.4;
      let clase = claseDe(columna, fila, clases.length, semilla);
      if (centro !== undefined) {
        retraso = 14 + distancia * 11;
        clase = Math.min(Math.floor(distancia / 1.7), clases.length - 1);
      }
      const avance = tramo(cuadro, retraso, retraso + 14);
      const ancho = PASO - 18 - azar(fila * 9 + columna, 4) * 14;
      const alto = PASO - 18 - azar(columna * 7 + fila, 6) * 14;
      manzanas.push(
        <g key={`${fila}-${columna}`} transform={`translate(${columna * PASO} ${fila * PASO})`}>
          <rect width={ancho} height={alto} rx={12} fill="rgba(255,255,255,0.12)" stroke="rgba(190,232,245,0.6)" strokeWidth={3} />
          <rect width={ancho} height={alto} rx={12} fill={color(clases[clase].color)} opacity={avance * 0.92} />
        </g>,
      );
    }
  }
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <clipPath id="plano-de-manzanas"><rect x={60} y={y} width={960} height={720} rx={36} /></clipPath>
        <g clipPath="url(#plano-de-manzanas)">
          <rect x={60} y={y} width={960} height={720} fill="rgba(8,26,36,0.55)" />
          <g transform={`translate(${34 - cuadro * 0.12} ${y - 60}) rotate(-7 480 360)`}>{manzanas}</g>
          <path d={`M60 ${y + 610} L1020 ${y + 380}`} stroke="rgba(255,255,255,0.8)" strokeWidth={20} />
        </g>
      </svg>
      {centro !== undefined && (
        <Entra desde={2} origen="centro" x={440} y={y + 235} flota={5}>
          <IconoEnCirculo nombre={centro} diametro={190} fondo={colores.blanco} trazo={colores.oscuro} />
        </Entra>
      )}
      <Entra desde={26} origen="cerca" x={60} y={y + 744} ancho={960} flota={0} estilo={{display: 'flex', flexWrap: 'wrap', justifyContent: 'center', gap: '10px 34px', fontSize: 44, fontWeight: 600, textShadow: SOMBRA}}>
        {clases.filter((clase) => clase.rotulo !== undefined).map((clase) => (
          <span key={clase.rotulo} style={{display: 'flex', alignItems: 'center', gap: 14}}>
            <span style={{width: 38, height: 38, borderRadius: 10, background: color(clase.color)}} />
            {clase.rotulo}
          </span>
        ))}
      </Entra>
      {rotulo && (
        <Entra desde={34} origen="cerca" x={60} y={y + 806} ancho={960} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.2, opacity: 0.92, textShadow: SOMBRA}}>
          {rotulo}
        </Entra>
      )}
    </>
  );
};

const CASAS_POR_LOCALIDAD = 46;

/** Dos localidades que crecen hasta tocarse. */
export const Union = ({izquierda, derecha, resultado, y = 480}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const crecimiento = tramo(cuadro, 8, 96);
  const casas = [];
  [{x: 300, tono: 'a0'}, {x: 780, tono: 'amarillo'}].forEach((nucleo, lado) => {
    for (let indice = 0; indice < CASAS_POR_LOCALIDAD; indice += 1) {
      const angulo = azar(indice, lado + 1) * Math.PI * 2;
      const distancia = Math.sqrt((indice + 1) / CASAS_POR_LOCALIDAD) * 285;
      const umbral = indice / CASAS_POR_LOCALIDAD;
      const avance = Math.min(Math.max((crecimiento * 1.15 - umbral) * 8, 0), 1);
      casas.push(
        <g key={`${lado}-${indice}`} transform={`translate(${nucleo.x + Math.cos(angulo) * distancia} ${y + 330 + Math.sin(angulo) * distancia * 0.9}) scale(${avance})`}>
          <path d="M0 -34 L34 -4 L24 -4 L24 30 L-24 30 L-24 -4 L-34 -4 Z" fill={color(nucleo.tono)} stroke="rgba(8,26,36,0.7)" strokeWidth={4} />
        </g>,
      );
    }
  });
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>{casas}</svg>
      <Entra desde={6} x={60} y={y - 40} ancho={480} flota={0} estilo={{textAlign: 'center', fontSize: 50, fontWeight: 800, textShadow: SOMBRA}}>{izquierda}</Entra>
      <Entra desde={12} x={540} y={y - 40} ancho={480} flota={0} estilo={{textAlign: 'center', fontSize: 50, fontWeight: 800, textShadow: SOMBRA}}>{derecha}</Entra>
      <Entra desde={84} origen="centro" x={170} y={y + 680} ancho={740} estilo={{textAlign: 'center'}}>
        <Forma nombre="franja_titulo" color={colores.principal} estilo={{left: 0, top: 0, width: 740, height: 116}} />
        <div style={{position: 'relative', fontSize: 56, fontWeight: 800, lineHeight: '108px'}}>{resultado}</div>
      </Entra>
    </>
  );
};

const CURVA = [[150, 1060], [420, 1130], [250, 760], [620, 800], [560, 470], [900, 560]];

const puntoDeCurva = (avance) => {
  const [inicio, control1, control2, mitad, control3, fin] = CURVA;
  const bezier = (a, b, c, d, u) => [0, 1].map((eje) => (1 - u) ** 3 * a[eje] + 3 * (1 - u) ** 2 * u * b[eje] + 3 * (1 - u) * u ** 2 * c[eje] + u ** 3 * d[eje]);
  if (avance < 0.5) {
    return bezier(inicio, control1, control2, mitad, avance * 2);
  }
  return bezier(mitad, [mitad[0] + 370, mitad[1] + 40], control3, fin, (avance - 0.5) * 2);
};

/** Un vehículo recorre el camino entre la casa y el destino; los hitos se encienden al pasar. */
export const Camino = ({origen, destino, movil = 'car', hitos = []}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const momentos = useMomentos(hitos.concat([{}]));
  // Se detiene antes de tapar el destino.
  const avance = tramo(cuadro, 6, 110) * 0.86;
  const [x, y] = puntoDeCurva(avance);
  const muestras = Array.from({length: 61}, (_, indice) => puntoDeCurva(indice / 60).join(' ')).join('L');
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <path d={`M${muestras}`} fill="none" stroke="rgba(8,26,36,0.75)" strokeWidth={74} strokeLinecap="round" />
        <path d={`M${muestras}`} fill="none" stroke="#5b6c77" strokeWidth={60} strokeLinecap="round" />
        <path d={`M${muestras}`} fill="none" stroke="#f4d35e" strokeWidth={7} strokeDasharray="30 26" />
      </svg>
      <Entra desde={0} origen="centro" x={60} y={960} flota={4}><IconoEnCirculo nombre={origen.icono} diametro={190} fondo={color('a0')} /></Entra>
      <Entra desde={4} x={30} y={1160} ancho={330} flota={0} estilo={{fontSize: 46, fontWeight: 700, textAlign: 'center', textShadow: SOMBRA, lineHeight: 1.12}}>{origen.texto}</Entra>
      <Entra desde={6} origen="centro" x={800} y={455} flota={4}><IconoEnCirculo nombre={destino.icono} diametro={210} fondo={colores.blanco} trazo={colores.oscuro} /></Entra>
      <Entra desde={10} x={700} y={672} ancho={360} flota={0} estilo={{fontSize: 46, fontWeight: 700, textAlign: 'center', textShadow: SOMBRA, lineHeight: 1.12}}>{destino.texto}</Entra>
      <div style={{position: 'absolute', left: x - 62, top: y - 62, width: 124, height: 124, borderRadius: '50%', background: colores.amarillo, display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: '0 14px 30px rgba(0,0,0,0.4)'}}>
        <Icono nombre={movil} tamano={78} color={TINTA} grosor={2.2} />
      </div>
      {hitos.map((hito, posicion) => (
        <Entra key={hito.texto} desde={momentos[posicion]} origen="centro" x={hito.x} y={hito.y} estilo={{background: PANEL_OSCURO, borderRadius: 22, padding: '14px 24px', display: 'flex', alignItems: 'center', gap: 16, fontSize: 44, fontWeight: 700, whiteSpace: 'nowrap', border: `4px solid ${color(colorEnOrden(hito, posicion))}`}}>
          {hito.icono && <Icono nombre={hito.icono} tamano={54} color={color(colorEnOrden(hito, posicion))} />}
          {hito.texto}
        </Entra>
      ))}
    </>
  );
};
