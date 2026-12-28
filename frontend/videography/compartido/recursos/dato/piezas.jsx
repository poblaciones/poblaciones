/** Elementos de dibujo de las piezas «Dato». */
import React from 'react';
import {Img, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import provincias from '../geografia/provincias.json';
import {TextoEfecto, conMiles} from '../comunes/TextoEfecto';
import {CUERPOS, colores, fuente, tramo} from '../comunes/identidad';
import {useAcento} from '../comunes/paleta';

export const blanco = {fontFamily: fuente, color: colores.blanco};
export const ROJO_SUAVE = '#ff8a65';

/**
 * Cuadro de la escena en que la voz llega a «fragmento», que debe figurar en el texto de la línea.
 * Sin los tiempos de la voz (pruebas y editor) se estima por la posición en el texto.
 */
export const cuadroDe = (linea, fragmento, fps) => {
  const posicion = linea.texto.indexOf(fragmento);
  if (posicion === -1) {
    throw new Error(`La escena «${linea.escena}» necesita «${fragmento}» en su texto.`);
  }
  if (linea.palabras !== undefined) {
    const palabra = linea.palabras.find((candidata) => candidata.caracter >= posicion);
    if (palabra !== undefined) {
      return Math.round(palabra.segundo * fps);
    }
  }
  return Math.round((posicion / linea.texto.length) * linea.cuadrosHablados);
};

export const useEntrada = (desde) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  return spring({frame: cuadro - desde, fps, config: {damping: 14, mass: 0.7}});
};

export const Titulo = ({texto}) => <TextoEfecto texto={texto} arriba={290} cuerpo={72} franja={colores.oscuro} />;

export const Aparece = ({desde = 0, x = 0, y, ancho = 1080, children}) => {
  const entrada = useEntrada(desde);
  return (
    <div
      style={{
        ...blanco,
        position: 'absolute',
        left: x,
        top: y,
        width: ancho,
        textAlign: 'center',
        opacity: Math.min(Math.max(entrada * 1.5, 0), 1),
        transform: `translateY(${(1 - entrada) * 60}px)`,
      }}
    >
      {children}
    </div>
  );
};

export const Cifra = ({valor, desde = 0, y, x = 0, ancho = 1080, cuerpo = 190, color = colores.amarillo, sufijo = ''}) => {
  const cuadro = useCurrentFrame();
  const avance = tramo(cuadro, desde, desde + 28);
  return (
    <Aparece desde={desde} x={x} y={y} ancho={ancho}>
      <span style={{fontSize: cuerpo, fontWeight: 800, color, lineHeight: 1.05}}>
        {conMiles(Math.round(valor * avance))}
        {sufijo}
      </span>
    </Aparece>
  );
};

export const Texto = ({desde = 0, y, x = 0, ancho = 1080, cuerpo = CUERPOS.dato, color = colores.blanco, peso = 600, children}) => (
  <Aparece desde={desde} x={x} y={y} ancho={ancho}>
    <span style={{fontSize: cuerpo, fontWeight: peso, color, lineHeight: 1.25}}>{children}</span>
  </Aparece>
);

const LIMITES = {oeste: -73.6, este: -53.6, norte: -21.7, sur: -55.2};
const COMPRESION = Math.cos((38 * Math.PI) / 180);

const proyeccion = (alto) => {
  const escala = alto / (LIMITES.norte - LIMITES.sur);
  const ancho = (LIMITES.este - LIMITES.oeste) * COMPRESION * escala;
  const punto = ([longitud, latitud]) => [(longitud - LIMITES.oeste) * COMPRESION * escala, (LIMITES.norte - latitud) * escala];
  return {ancho, punto};
};

/** Argentina por provincias (código INDEC). `relleno(codigo)` da el color de cada una; `marca` señala un lugar. */
export const MapaPais = ({x, y, alto, relleno, marca, desde = 0, desdeDeLaMarca = 12}) => {
  const colorDeLaMarca = useAcento(0);
  const entrada = useEntrada(desde);
  const entradaDeLaMarca = useEntrada(desdeDeLaMarca);
  const cuadro = useCurrentFrame();
  const {ancho, punto} = proyeccion(alto);
  let lugar = null;
  if (marca !== undefined) {
    lugar = punto(marca);
  }
  return (
    <svg
      width={ancho}
      height={alto}
      style={{position: 'absolute', left: x, top: y, overflow: 'visible', opacity: Math.min(entrada * 1.5, 1), transform: `scale(${0.85 + entrada * 0.15})`}}
    >
      {Object.entries(provincias).map(([codigo, provincia]) =>
        provincia.anillos.map((anillo, indice) => (
          <polygon
            key={`${codigo}-${indice}`}
            points={anillo.map((vertice) => punto(vertice).join(',')).join(' ')}
            fill={relleno(codigo)}
            stroke={colores.oscuro}
            strokeWidth={1.5}
          />
        )),
      )}
      {lugar && (
        <g transform={`translate(${lugar[0]} ${lugar[1]})`} style={{opacity: Math.min(entradaDeLaMarca * 2, 1)}}>
          <circle r={18 + ((cuadro % 30) / 30) * 40} fill="none" stroke={colorDeLaMarca} strokeWidth={4} opacity={1 - (cuadro % 30) / 30} />
          <circle r={14 * entradaDeLaMarca} fill={colorDeLaMarca} stroke={colores.blanco} strokeWidth={4} />
        </g>
      )}
    </svg>
  );
};

/** Diez siluetas, de las cuales se pintan `pintadas` (admite fracciones). */
export const Figuras = ({x = 100, y, pintadas, desde = 0, porFila = 5, color}) => {
  const cuadro = useCurrentFrame();
  const acento = useAcento(0);
  let relleno = acento;
  if (color !== undefined) {
    relleno = color;
  }
  const avance = tramo(cuadro, desde, desde + 24) * pintadas;
  const figuras = [];
  for (let indice = 0; indice < 10; indice += 1) {
    const columna = indice % porFila;
    const fila = Math.floor(indice / porFila);
    const llenado = Math.min(Math.max(avance - indice, 0), 1);
    figuras.push(
      <g key={indice} transform={`translate(${columna * 176 + 88} ${fila * 210})`}>
        <clipPath id={`figura-${y}-${indice}`}>
          <rect x={-60} y={0} width={120 * llenado} height={190} />
        </clipPath>
        <g fill="rgba(255,255,255,0.25)">
          <circle cx={0} cy={36} r={34} />
          <path d="M-52 184 L-52 134 Q-52 80 0 80 Q52 80 52 134 L52 184 Z" />
        </g>
        <g fill={relleno} clipPath={`url(#figura-${y}-${indice})`}>
          <circle cx={0} cy={36} r={34} />
          <path d="M-52 184 L-52 134 Q-52 80 0 80 Q52 80 52 134 L52 184 Z" />
        </g>
      </g>,
    );
  }
  return (
    <svg width={porFila * 176} height={Math.ceil(10 / porFila) * 210} style={{position: 'absolute', left: x, top: y, overflow: 'visible'}}>
      {figuras}
    </svg>
  );
};

/** Barras verticales; `barras` es una lista de {rotulo, valor, color} y `formato` escribe cada valor. */
export const Barras = ({barras, base = 1180, altoMaximo = 520, desde = 8, intervalo = 14, formato = conMiles, x = 90, ancho = 900}) => {
  const cuadro = useCurrentFrame();
  const maximo = Math.max(...barras.map((barra) => barra.valor));
  const paso = ancho / barras.length;
  return (
    <>
      {barras.map((barra, posicion) => {
        const inicio = desde + posicion * intervalo;
        const avance = tramo(cuadro, inicio, inicio + 18);
        const alto = (barra.valor / maximo) * altoMaximo * avance;
        const izquierda = x + posicion * paso + paso * 0.12;
        const anchoDeBarra = paso * 0.76;
        return (
          <div key={barra.rotulo} style={{...blanco, opacity: Math.min(avance * 3, 1)}}>
            <div style={{position: 'absolute', left: izquierda, top: base - alto, width: anchoDeBarra, height: alto, background: barra.color, borderRadius: '16px 16px 0 0'}} />
            <div style={{position: 'absolute', left: izquierda - 20, width: anchoDeBarra + 40, top: base - alto - 80, textAlign: 'center', fontSize: 56, fontWeight: 800}}>
              {formato(barra.valor)}
            </div>
            <div style={{position: 'absolute', left: izquierda - 20, width: anchoDeBarra + 40, top: base + 14, textAlign: 'center', fontSize: CUERPOS.dato}}>
              {barra.rotulo}
            </div>
          </div>
        );
      })}
    </>
  );
};

/** La foto del lugar (guion.foto_del_lugar), en un marco con un acercamiento lento. Su crédito va en la descripción. */
export const FotoDelLugar = ({x = 90, y, ancho = 900, alto = 640, desde = 0}) => {
  const cuadro = useCurrentFrame();
  const entrada = useEntrada(desde);
  const acercamiento = 1 + 0.08 * tramo(cuadro, desde, desde + 240);
  return (
    <div
      style={{
        position: 'absolute',
        left: x,
        top: y,
        width: ancho,
        height: alto,
        borderRadius: 28,
        overflow: 'hidden',
        border: `6px solid ${colores.blanco}`,
        boxShadow: '0 24px 48px rgba(0,0,0,0.35)',
        opacity: Math.min(entrada * 1.5, 1),
        transform: `scale(${0.92 + entrada * 0.08})`,
      }}
    >
      <Img
        src={staticFile('lugar/foto.jpg')}
        style={{width: '100%', height: '100%', objectFit: 'cover', transform: `scale(${acercamiento})`}}
      />
    </div>
  );
};
