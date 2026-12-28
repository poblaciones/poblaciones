import React, {useLayoutEffect, useRef} from 'react';

const NORTE = -21.8;
const ALTO_DEL_PAIS_EN_GRADOS = 33.3;
// Parte del avance que sigue el orden de norte a sur; el resto es azar, para que no se vea como una cortina.
const PESO_DEL_BARRIDO = 0.7;
const DURACION_DEL_DESTELLO = 0.06;

const azar = (indice) => {
  const valor = Math.sin(indice * 12.9898 + 4.1414) * 43758.5453;
  return valor - Math.floor(valor);
};

const gradosAPixeles = (vista) => {
  const compresion = Math.cos((vista.latitud * Math.PI) / 180);
  return ([longitud, latitud]) => [
    vista.x + (longitud - vista.longitud) * compresion * vista.escala,
    vista.y - (latitud - vista.latitud) * vista.escala,
  ];
};

export const proyectar = (lonlat, vista) => gradosAPixeles(vista)(lonlat);

// Vuelo entre dos vistas: la escala crece en forma geométrica y el centro la acompaña sin perder el destino.
export const volarEntre = (origen, destino, avance) => {
  const escala = Math.exp(Math.log(origen.escala) * (1 - avance) + Math.log(destino.escala) * avance);
  let recorrido = avance;
  if (origen.escala !== destino.escala) {
    recorrido = (1 / origen.escala - 1 / escala) / (1 / origen.escala - 1 / destino.escala);
  }
  const mezclar = (campo) => origen[campo] + (destino[campo] - origen[campo]) * recorrido;
  return {longitud: mezclar('longitud'), latitud: mezclar('latitud'), x: mezclar('x'), y: mezclar('y'), escala};
};

const dibujarCapa = (lienzo, capa, aPixeles, ancho, alto) => {
  lienzo.fillStyle = capa.color;
  lienzo.globalAlpha = capa.opacidad;
  capa.puntos.forEach((punto, indice) => {
    const orden = (NORTE - punto[1]) / ALTO_DEL_PAIS_EN_GRADOS;
    const umbral = orden * PESO_DEL_BARRIDO + azar(indice) * (1 - PESO_DEL_BARRIDO);
    if (capa.progreso >= umbral) {
      const [x, y] = aPixeles(punto);
      if (x > -20 && x < ancho + 20 && y > -20 && y < alto + 20) {
        const destello = Math.max(0, 1 - (capa.progreso - umbral) / DURACION_DEL_DESTELLO);
        lienzo.beginPath();
        lienzo.arc(x, y, capa.radio * (1 + destello * 1.6), 0, Math.PI * 2);
        lienzo.fill();
      }
    }
  });
};

// Miles de puntos reales sobre un lienzo transparente. capas: [{puntos, color, radio, progreso, opacidad}]
export const MapaPuntos = ({capas, vista, ancho = 1080, alto = 1920}) => {
  const referencia = useRef(null);
  useLayoutEffect(() => {
    const lienzo = referencia.current.getContext('2d');
    lienzo.clearRect(0, 0, ancho, alto);
    const aPixeles = gradosAPixeles(vista);
    for (const capa of capas) {
      if (capa.opacidad > 0 && capa.progreso > 0) {
        dibujarCapa(lienzo, capa, aPixeles, ancho, alto);
      }
    }
  });
  return <canvas ref={referencia} width={ancho} height={alto} style={{position: 'absolute', left: 0, top: 0}} />;
};
