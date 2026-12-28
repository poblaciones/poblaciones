import React from 'react';
import {Img, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {colores} from '../../recursos/comunes/identidad';
import {FondoTrama} from '../../recursos/comunes/FondoTrama';
import {tonoDe} from '../../recursos/comunes/tonos';
import {DEGRADADOS} from './fondos';
import {usePieza} from './nucleo';

export const tintaDe = (apertura) => {
  if (tonoDe(apertura).esClaro) {
    return {texto: colores.oscuro, resalte: colores.oscuro, suave: 'rgba(4, 109, 137, 0.14)', tarjeta: '#ffffff'};
  }
  return {texto: colores.blanco, resalte: colores.amarillo, suave: 'rgba(255, 255, 255, 0.13)', tarjeta: 'rgba(255, 255, 255, 0.1)'};
};

export const useEntrada = (retraso = 0) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  return spring({frame: cuadro - retraso, fps, config: {damping: 15, mass: 0.7}});
};

/** La imagen de publicación recortada a su caja; `foco` es el punto que no debe quedar afuera. */
export const Foto = ({imagen, foco = '50% 50%', escala = 1, filtro, estilo}) => (
  <div style={{position: 'absolute', overflow: 'hidden', ...estilo}}>
    <Img
      src={staticFile(imagen)}
      style={{
        width: '100%',
        height: '100%',
        objectFit: 'cover',
        objectPosition: foco,
        transform: `scale(${escala})`,
        transformOrigin: foco,
        filter: filtro,
      }}
    />
  </div>
);

/** La imagen completa, sin recorte, sobre una copia desenfocada: para piezas apaisadas o con texto. */
export const FotoEntera = ({imagen, proporcion, arriba, altoMaximo, escala = 1}) => {
  let ancho = 1080;
  let alto = ancho / proporcion;
  if (alto > altoMaximo) {
    alto = altoMaximo;
    ancho = alto * proporcion;
  }
  return (
    <Foto
      imagen={imagen}
      escala={escala}
      estilo={{left: (1080 - ancho) / 2, top: arriba + (altoMaximo - alto) / 2, width: ancho, height: alto}}
    />
  );
};

/** Fondo de las carátulas que no ocupan toda la pantalla con la foto: la trama en el color de la pieza. */
export const FondoDeTono = () => {
  const {color} = usePieza();
  const [inicio, fin] = DEGRADADOS[color];
  return <FondoTrama colorInicio={inicio} colorFin={fin} opacidad={0.2} />;
};
