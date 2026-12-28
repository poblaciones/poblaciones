import React from 'react';
import {spring, useCurrentFrame, useVideoConfig} from 'remotion';
import {Forma, colores, fuente, tramo} from './identidad';

const CUADROS_ENTRE_PALABRAS = 3;

// Las palabras caen de a una; con «franja», una pincelada se despliega detrás del renglón.
export const TextoEfecto = ({
  texto,
  arriba,
  izquierda = 60,
  ancho = 960,
  cuerpo = 80,
  color = colores.blanco,
  franja = null,
  retraso = 0,
}) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  const despliegue = tramo(cuadro, retraso, retraso + 12);
  return (
    <div style={{position: 'absolute', top: arriba, left: izquierda, width: ancho, textAlign: 'center'}}>
      {franja && (
        <Forma
          nombre="franja_titulo"
          color={franja}
          estilo={{left: 0, top: 0, width: ancho * despliegue, height: cuerpo * 1.35}}
        />
      )}
      <div style={{position: 'relative', fontFamily: fuente, fontWeight: 800, fontSize: cuerpo, lineHeight: 1.3, color}}>
        {texto.split(' ').map((palabra, indice) => {
          const caida = spring({
            frame: cuadro - retraso - indice * CUADROS_ENTRE_PALABRAS,
            fps,
            config: {damping: 11, mass: 0.6},
          });
          return (
            <span
              key={`${palabra}-${indice}`}
              style={{
                display: 'inline-block',
                marginRight: '0.25em',
                opacity: Math.min(caida * 1.5, 1),
                transform: `translateY(${(1 - caida) * -90}px) rotate(${(1 - caida) * -9}deg) scale(${0.6 + caida * 0.4})`,
              }}
            >
              {palabra}
            </span>
          );
        })}
      </div>
    </div>
  );
};

export const conMiles = (numero) => String(numero).replace(/\B(?=(\d{3})+(?!\d))/g, '.');

export const conComa = (numero) => numero.toFixed(1).replace('.', ',');

export const Contador = ({valor, retraso = 0, duracion = 24}) => {
  const cuadro = useCurrentFrame();
  return conMiles(Math.round(valor * tramo(cuadro, retraso, retraso + duracion)));
};
