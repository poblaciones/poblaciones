/**
 * Implementación mínima, para el navegador, de la interfaz de Remotion que usan los componentes de los reels.
 * El empaquetador reemplaza «remotion» por este archivo: las escenas se escriben una sola vez y sirven tanto
 * para filmar un reel como para reproducir una síntesis en la página.
 */
import React, {createContext, useContext} from 'react';

const CuadroContext = createContext(0);
const VideoContext = createContext({fps: 30, width: 1080, height: 1920, durationInFrames: 1});
const estaticos = {};

export const ConVideo = ({cuadro, configuracion, children}) => (
  <VideoContext.Provider value={configuracion}>
    <CuadroContext.Provider value={cuadro}>{children}</CuadroContext.Provider>
  </VideoContext.Provider>
);

export const registrarEstaticos = (archivos) => Object.assign(estaticos, archivos);

export const staticFile = (nombre) => {
  const contenido = estaticos[nombre];
  if (contenido === undefined) {
    throw new Error(`El archivo «${nombre}» no está incluido en el visualizador.`);
  }
  return contenido;
};

export const useCurrentFrame = () => useContext(CuadroContext);
export const useVideoConfig = () => useContext(VideoContext);
export const getInputProps = () => ({});
export const delayRender = () => 0;
export const continueRender = () => undefined;
export const cancelRender = (error) => {
  throw error;
};

const OCUPA_TODO = {position: 'absolute', top: 0, left: 0, right: 0, bottom: 0, width: '100%', height: '100%', display: 'flex', flexDirection: 'column'};

export const AbsoluteFill = ({style, children}) => <div style={{...OCUPA_TODO, ...style}}>{children}</div>;
export const Img = ({src, style}) => <img src={src} style={style} alt="" />;

/** Monta su contenido solo durante su tramo y le da un cuadro propio, que empieza en cero. */
export const Sequence = ({from, durationInFrames, children}) => {
  const cuadro = useCurrentFrame();
  if (cuadro < from || cuadro >= from + durationInFrames) {
    return null;
  }
  return (
    <CuadroContext.Provider value={cuadro - from}>
      <AbsoluteFill>{children}</AbsoluteFill>
    </CuadroContext.Provider>
  );
};

const RIGIDEZ_PREDETERMINADA = 100;

/** Oscilador amortiguado que va de 0 a 1, con los mismos parámetros que el «spring» de Remotion. */
export const spring = ({frame, fps, config = {}}) => {
  const {damping = 10, mass = 1, stiffness = RIGIDEZ_PREDETERMINADA} = config;
  if (frame <= 0) {
    return 0;
  }
  const segundos = frame / fps;
  const pulsacion = Math.sqrt(stiffness / mass);
  const amortiguacion = damping / (2 * Math.sqrt(stiffness * mass));
  const envolvente = Math.exp(-amortiguacion * pulsacion * segundos);
  if (amortiguacion < 1) {
    const oscilacion = pulsacion * Math.sqrt(1 - amortiguacion * amortiguacion);
    const relacion = (amortiguacion * pulsacion) / oscilacion;
    return 1 - envolvente * (Math.cos(oscilacion * segundos) + relacion * Math.sin(oscilacion * segundos));
  }
  return 1 - Math.exp(-pulsacion * segundos) * (1 + pulsacion * segundos);
};

export const Easing = {
  cubic: (avance) => avance * avance * avance,
  inOut: (curva) => (avance) => {
    if (avance < 0.5) {
      return curva(avance * 2) / 2;
    }
    return 1 - curva((1 - avance) * 2) / 2;
  },
};

/** Solo el caso que usan los reels: dos puntos, con los extremos recortados. */
export const interpolate = (valor, [desde, hasta], [inicio, fin], {easing}) => {
  const avance = Math.min(Math.max((valor - desde) / (hasta - desde), 0), 1);
  return inicio + (fin - inicio) * easing(avance);
};
