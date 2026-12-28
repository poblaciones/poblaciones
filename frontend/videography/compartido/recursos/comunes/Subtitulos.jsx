import React from 'react';
import {getInputProps, useCurrentFrame} from 'remotion';
import {CUERPOS, colores, fuente} from './identidad';

const CARACTERES_POR_BLOQUE = 42;
// Sin recuadro, el contraste sobre las pantallas claras depende de las dos primeras sombras, cercanas a la letra.
const SOMBRA_DE_SUBTITULO = [
  '0 0 4px rgba(4, 22, 44, 1)',
  '0 0 10px rgba(4, 22, 44, 0.95)',
  '0 4px 18px rgba(4, 22, 44, 0.85)',
  '0 0 34px rgba(4, 22, 44, 0.6)',
].join(', ');
// Un bloque no termina en estas palabras: quedan al comienzo del siguiente.
const PALABRAS_QUE_NO_CIERRAN = ['que', 'de', 'del', 'a', 'y', 'o', 'con', 'en', 'por', 'para', 'la', 'el', 'tu', 'su', 'un', 'una'];

const pasarEnlacesAlSiguiente = (bloque) => {
  const palabras = bloque.split(' ');
  const enlaces = [];
  while (palabras.length > 1 && PALABRAS_QUE_NO_CIERRAN.includes(palabras[palabras.length - 1].toLowerCase())) {
    enlaces.unshift(palabras.pop());
  }
  return {cerrado: palabras.join(' '), resto: enlaces.join(' ')};
};

// Reparte una oración en bloques de largo parejo para que no quede una palabra suelta al final.
const partirOracion = (oracion) => {
  const cantidad = Math.ceil(oracion.length / CARACTERES_POR_BLOQUE);
  const largoObjetivo = oracion.length / cantidad;
  const bloques = [];
  let actual = '';
  for (const palabra of oracion.split(' ')) {
    const candidato = `${actual} ${palabra}`.trim();
    const sePasa = candidato.length - largoObjetivo > palabra.length / 2;
    if (sePasa && actual !== '' && bloques.length < cantidad - 1) {
      const {cerrado, resto} = pasarEnlacesAlSiguiente(actual);
      bloques.push(cerrado);
      actual = `${resto} ${palabra}`.trim();
    } else {
      actual = candidato;
    }
  }
  bloques.push(actual);
  return bloques;
};

const partirEnBloques = (texto) => texto.split(/(?<=[.?!:]) /).flatMap(partirOracion);

// Con los tiempos de las palabras, cada bloque aparece cuando se empieza a decir.
const bloqueSegunPalabras = (texto, palabras, segundo) => {
  let visible = '';
  let buscarDesde = 0;
  for (const bloque of partirEnBloques(texto)) {
    const comienzo = texto.indexOf(bloque, buscarDesde);
    buscarDesde = comienzo + bloque.length;
    const primera = palabras.find((palabra) => palabra.caracter >= comienzo);
    if (visible === '' || (primera !== undefined && segundo >= primera.segundo)) {
      visible = bloque;
    }
  }
  return visible;
};

// Sin esos tiempos, cada bloque ocupa un tiempo proporcional a su largo.
const bloqueSegunAvance = (texto, avance) => {
  const bloques = partirEnBloques(texto);
  const largoTotal = bloques.reduce((suma, bloque) => suma + bloque.length, 0);
  let acumulado = 0;
  for (const bloque of bloques) {
    acumulado += bloque.length;
    if (avance <= acumulado / largoTotal) {
      return bloque;
    }
  }
  return bloques[bloques.length - 1];
};

// El subtítulo no lleva punto ni coma al final: el cambio de subtítulo ya marca esa pausa. Los puntos suspensivos se conservan.
const sinPuntoNiComaFinal = (bloque) => bloque.replace(/(?<!\.)[.,]$/, '');

const bloqueVisible = ({texto, palabras, segundo, avance}) => {
  if (palabras === undefined) {
    return bloqueSegunAvance(texto, avance);
  }
  return bloqueSegunPalabras(texto, palabras, segundo);
};

/** Lo que muestra el subtítulo en un momento de la línea, para las gráficas que lo dibujan a su modo. */
export const textoDeSubtitulo = (momento) => sinPuntoNiComaFinal(bloqueVisible(momento));

export const Subtitulos = ({texto, palabras, segundo, avance, centroVertical, cuadrosConSubtitulo, conRecuadro}) => {
  const cuadro = useCurrentFrame();
  if (getInputProps().sinSubtitulos === true || cuadro >= cuadrosConSubtitulo) {
    return null;
  }
  const recuadro = {};
  if (conRecuadro) {
    recuadro.background = 'rgba(18, 30, 34, 0.84)';
    recuadro.borderRadius = 18;
  }
  return (
    <div
      style={{
        position: 'absolute',
        top: centroVertical - 110,
        height: 220,
        left: 60,
        right: 100,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <div
        style={{
          fontFamily: fuente,
          fontWeight: 700,
          fontSize: CUERPOS.subtitulo,
          lineHeight: 1.25,
          textAlign: 'center',
          textWrap: 'balance',
          color: colores.blanco,
          textShadow: SOMBRA_DE_SUBTITULO,
          padding: '16px 28px',
          ...recuadro,
        }}
      >
        {textoDeSubtitulo({texto, palabras, segundo, avance})}
      </div>
    </div>
  );
};
