import React, {useEffect, useState} from 'react';
import {Img, continueRender, delayRender, staticFile, interpolate, Easing} from 'remotion';
import tokens from '../identidad/tokens.json';
import formas from '../identidad/formas.json';
import {colores as coloresDelProyecto, degradados, logosALaDerecha, logosALaIzquierda, proyecto} from './proyecto';
import '@fontsource-variable/open-sans/wdth.css';
import '@fontsource/archivo-black/400.css';

export const colores = coloresDelProyecto;
export const fuente = "'Open Sans Variable', sans-serif";
// Tamaños mínimos para que el video se lea en un teléfono, sobre 1080 píxeles de ancho.
export const CUERPOS = tokens.video_vertical.cuerpos_px;

export const degradado = (nombre) => `linear-gradient(90deg, ${degradados[nombre].join(', ')})`;

export const useFuentesCargadas = () => {
  const [espera] = useState(() => delayRender('Carga de fuentes'));
  useEffect(() => {
    const pedidos = [
      document.fonts.load("400 40px 'Open Sans Variable'"),
      document.fonts.load("400 40px 'Archivo Black'"),
    ];
    Promise.all(pedidos).then(() => continueRender(espera));
  }, [espera]);
};

// Progreso de 0 a 1 entre dos fracciones de la duración de una escena.
export const tramo = (avance, desde, hasta) =>
  interpolate(avance, [desde, hasta], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
    easing: Easing.inOut(Easing.cubic),
  });

export const Forma = ({nombre, color, estilo}) => (
  <svg
    viewBox={formas[nombre].viewBox}
    preserveAspectRatio="none"
    style={{position: 'absolute', color, ...estilo}}
    dangerouslySetInnerHTML={{__html: formas[nombre].contenido}}
  />
);

// El isotipo se colorea con una máscara: sirve igual para un SVG o un PNG con transparencia.
const Isotipo = ({alto, color}) => {
  const {marca} = proyecto;
  const ancho = alto * marca.ancho_sobre_alto;
  if (marca.se_colorea) {
    const mascara = `url(${staticFile(marca.isotipo)}) center / contain no-repeat`;
    return <div style={{height: alto, width: ancho, flexShrink: 0, backgroundColor: color, WebkitMask: mascara, mask: mascara}} />;
  }
  return <Img src={staticFile(marca.isotipo)} style={{height: alto, width: ancho}} />;
};

export const MarcaDelProyecto = ({alto, color = colores.blanco}) => (
  <div style={{display: 'flex', alignItems: 'center', gap: alto * 0.14, color}}>
    <Isotipo alto={alto} color={color} />
    {proyecto.marca.palabra && (
      <span
        style={{
          fontFamily: fuente,
          fontWeight: 300,
          fontStretch: '87.5%',
          fontSize: alto * 0.56,
          letterSpacing: '0.08em',
          marginTop: alto * 0.24,
        }}
      >
        {proyecto.marca.palabra}
      </span>
    )}
  </div>
);

// Nombre anterior, para las escenas de videos ya hechos.
export const MarcaPoblaciones = MarcaDelProyecto;

const ColumnaDeLogos = ({logos}) => (
  <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 6}}>
    {logos.map((logo) => (
      <Img key={logo.archivo} src={staticFile(logo.archivo)} style={{width: logo.ancho}} />
    ))}
  </div>
);

/**
 * Pie con la marca y los logos institucionales a sus lados (en Poblaciones, CONICET a la izquierda; ODSA y UCA a la derecha).
 * Sin logos institucionales, la marca va sola y centrada.
 */
export const PieInstitucional = ({arriba}) => {
  let distribucion = 'space-between';
  if (logosALaIzquierda.length === 0 && logosALaDerecha.length === 0) {
    distribucion = 'center';
  }
  return (
    <div
      style={{
        position: 'absolute',
        top: arriba,
        left: 70,
        right: 70,
        display: 'flex',
        alignItems: 'center',
        justifyContent: distribucion,
      }}
    >
      {logosALaIzquierda.length > 0 && <ColumnaDeLogos logos={logosALaIzquierda} />}
      <MarcaDelProyecto alto={110} />
      {logosALaDerecha.length > 0 && <ColumnaDeLogos logos={logosALaDerecha} />}
    </div>
  );
};

// Nombre anterior, para las escenas de videos ya hechos.
export const PieTriple = PieInstitucional;
