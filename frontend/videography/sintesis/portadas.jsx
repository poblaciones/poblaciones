/** Variantes de portada. No llevan foto: la imagen de cada síntesis es el mapa o el contorno de su propio lugar. */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import {TituloDeApertura} from '../compartido/recursos/comunes/apertura';
import {colores, tramo} from '../compartido/recursos/comunes/identidad';
import {Entra, IconoEnCirculo, colorEnOrden, useColor, useEntrada, usePieza} from '../compartido/reels_de_cartografias/comun/nucleo';
import {trazadoEnCaja} from './geografia';

const APERTURA = {fondo: 'mapa', tono: 'petroleo'};
const ALTO_DE_RENGLON = 150;

const ALTO_DE_LA_VOLANTA = 90;
const BASE_DEL_TITULAR = 1590;

/** Altura a la que empieza un titular que se apoya sobre el subtítulo, según cuántos renglones tenga. */
const arribaDelTitular = (guion, preferida) => Math.min(preferida, BASE_DEL_TITULAR - ALTO_DE_LA_VOLANTA - ALTO_DE_RENGLON * guion.titulo.length);

/** Una volanta larga va en varios renglones: en uno solo quedaría ilegible. */
const LARGO_DE_VOLANTA_EN_UN_RENGLON = 28;
const LETRAS_POR_RENGLON_DE_VOLANTA = 30;
const ALTO_DE_RENGLON_DE_VOLANTA = 52;

const altoDeLaVolanta = (guion) => {
  if (guion.volanta.length <= LARGO_DE_VOLANTA_EN_UN_RENGLON) {
    return 110;
  }
  return Math.ceil(guion.volanta.length / LETRAS_POR_RENGLON_DE_VOLANTA) * ALTO_DE_RENGLON_DE_VOLANTA + 40;
};

/** Cuánto hay que subir un dibujo que termina en `abajo` para que no quede tapado por la volanta. */
const subidaPara = (guion, arribaDelTitulo, abajo) => Math.max(0, abajo + 20 - (arribaDelTitulo - altoDeLaVolanta(guion)));

const VolantaLarga = ({texto, abajo}) => (
  <Entra desde={2} origen="cerca" x={96} y={0} ancho={890} flota={0} estilo={{height: abajo, display: 'flex', alignItems: 'flex-end', fontFamily: "'Archivo Black', sans-serif", fontSize: 44, lineHeight: `${ALTO_DE_RENGLON_DE_VOLANTA}px`, color: colores.amarillo, textShadow: '0 3px 14px rgba(10, 28, 38, 0.9)', textWrap: 'balance'}}>
    {texto}
  </Entra>
);

const Titular = ({guion, arriba}) => {
  if (guion.volanta.length <= LARGO_DE_VOLANTA_EN_UN_RENGLON) {
    return <TituloDeApertura apertura={APERTURA} etiqueta={guion.volanta} renglones={guion.titulo} arriba={arriba} cuerpoMaximo={104} />;
  }
  return (
    <>
      <VolantaLarga texto={guion.volanta} abajo={arriba - 30} />
      <TituloDeApertura apertura={APERTURA} renglones={guion.titulo} arriba={arriba} cuerpoMaximo={104} />
    </>
  );
};

const Contorno = ({anillos, x, y, ancho, alto, relleno, desde = 2}) => {
  const entrada = useEntrada(desde);
  const cuadro = useCurrentFrame();
  const trazado = trazadoEnCaja(anillos, {x: ancho / 2, y: alto / 2, ancho, alto});
  return (
    <div style={{position: 'absolute', left: x, top: y, width: ancho, height: alto, opacity: Math.min(entrada * 1.5, 1), transform: `scale(${0.7 + entrada * 0.3}) translateY(${Math.sin(cuadro / 24) * 7}px)`}}>
      <svg width={ancho} height={alto} style={{overflow: 'visible', filter: 'drop-shadow(0 22px 26px rgba(0,0,0,0.4))'}}>
        <path d={trazado} fill={relleno} stroke="#ffffff" strokeWidth={6} strokeLinejoin="round" fillRule="evenodd" />
      </svg>
    </div>
  );
};

/** El contorno del lugar, con los íconos del tema apoyados en sus bordes. */
const PortadaDeContorno = ({guion}) => {
  const color = useColor();
  const {iconos} = guion.portada;
  const lugares = [[90, 330], [800, 420], [130, 800], [780, 850]];
  const subida = subidaPara(guion, arribaDelTitular(guion, 1200), 1000);
  return (
    <>
      <Contorno anillos={guion.mapa.anillos} x={190} y={330 - subida} ancho={700} alto={640} relleno={color('a0')} />
      {iconos.slice(0, 4).map((icono, posicion) => (
        <Entra key={icono} desde={10 + posicion * 6} origen="centro" x={lugares[posicion][0]} y={lugares[posicion][1] - subida} flota={11}>
          <IconoEnCirculo nombre={icono} diametro={170} fondo={color(colorEnOrden({}, posicion + 1))} />
        </Entra>
      ))}
      <Titular guion={guion} arriba={arribaDelTitular(guion, 1200)} />
    </>
  );
};

/** El mapa del país o de la provincia, con el lugar señalado; lo dibuja el mapa persistente. */
const PortadaDeMapa = ({guion}) => (
  <>
    <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(180deg, transparent 55%, rgba(6,30,42,0.75) 72%)'}} />
    <Titular guion={guion} arriba={arribaDelTitular(guion, 1240)} />
  </>
);

/** Un gran círculo con el ícono del tema y el contorno del lugar detrás. */
const PortadaDeEmblema = ({guion}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const {iconos} = guion.portada;
  const radio = 330;
  // Con tres renglones el titular sube, y el emblema con él.
  const centro = 690 - subidaPara(guion, arribaDelTitular(guion, 1210), 690 + radio + 75);
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <circle cx={540} cy={centro} r={radio} fill="none" stroke="rgba(255,255,255,0.45)" strokeWidth={4} strokeDasharray="4 22" strokeLinecap="round" transform={`rotate(${cuadro * 0.25} 540 ${centro})`} />
      </svg>
      <Contorno anillos={guion.mapa.anillos} x={330} y={centro - 210} ancho={420} alto={420} relleno={color('amarillo')} />
      {iconos.slice(0, 5).map((icono, posicion) => {
        const cantidad = Math.min(iconos.length, 5);
        const angulo = ((posicion / cantidad) * 360 - 90 + cuadro * 0.12) * (Math.PI / 180);
        return (
          <Entra key={icono} desde={8 + posicion * 6} origen="centro" x={540 + Math.cos(angulo) * radio - 75} y={centro + Math.sin(angulo) * radio - 75} flota={0}>
            <IconoEnCirculo nombre={icono} diametro={150} fondo={color(['a0', 'a1', 'a2'][posicion % 3])} />
          </Entra>
        );
      })}
      <Titular guion={guion} arriba={arribaDelTitular(guion, 1210)} />
    </>
  );
};

/** Bandas inclinadas en los colores de la paleta, con el contorno en el centro y el titular arriba. */
const PortadaDeBandas = ({guion}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const {iconos} = guion.portada;
  const bandas = [['a0', 760], ['a1', 900], ['a2', 1040]];
  const arribaDelContorno = Math.max(780, 420 + ALTO_DE_LA_VOLANTA + ALTO_DE_RENGLON * guion.titulo.length + 40);
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        {bandas.map(([tono, y], posicion) => {
          const avance = tramo(cuadro, posicion * 5, 22 + posicion * 5);
          return <path key={tono} d={`M-40 ${y + 160} L${-40 + 1160 * avance} ${y + 160 - 270 * avance} l0 128 L-40 ${y + 288} Z`} fill={color(tono)} opacity={0.8} />;
        })}
      </svg>
      <Contorno anillos={guion.mapa.anillos} x={270} y={arribaDelContorno} ancho={540} alto={500} relleno={colores.oscuro} desde={8} />
      <Entra desde={18} origen="centro" x={790} y={arribaDelContorno + 390} flota={9}>
        <IconoEnCirculo nombre={iconos[0]} diametro={210} fondo={colores.amarillo} />
      </Entra>
      <Titular guion={guion} arriba={420} />
    </>
  );
};

const VARIANTES = {contorno: PortadaDeContorno, mapa: PortadaDeMapa, emblema: PortadaDeEmblema, bandas: PortadaDeBandas};

export const ALTURA_DE_SUBTITULO_EN_PORTADA = 1640;
export const ALTO_POR_RENGLON = ALTO_DE_RENGLON;

export const Portada = () => {
  const guion = usePieza();
  const Variante = VARIANTES[guion.portada.variante];
  if (Variante === undefined) {
    throw new Error(`La portada «${guion.portada.variante}» no existe: ${Object.keys(VARIANTES).join(', ')}.`);
  }
  return <Variante guion={guion} />;
};
