/** Cada escena del guion declara un título y una lista de bloques; aquí se asocia cada tipo con su componente. */
import React from 'react';
import {Carteles, CifraGrande, Emblema, Etiqueta, Ficha, Formulario, Frase, Globos, Pastillas, Texto} from './bloques_de_texto';
import {Anillo, Barras, Columnas, Contornos, Escala, Linea, Llamados, Repetidas, Siluetas, Superficies, Tiempo} from './bloques_de_graficos';
import {Bosque, Calle, Capas, Copia, Lluvia, Papeles, Pasacintas, Relieve, Senales, Termometros, TituloDeEscena} from './bloques_de_dibujo';
import {Camino, Manzanas, Union} from './bloques_de_ciudad';

const BLOQUES = {
  anillo: Anillo,
  barras: Barras,
  bosque: Bosque,
  calle: Calle,
  camino: Camino,
  capas: Capas,
  carteles: Carteles,
  cifra: CifraGrande,
  columnas: Columnas,
  contornos: Contornos,
  copia: Copia,
  emblema: Emblema,
  escala: Escala,
  etiqueta: Etiqueta,
  ficha: Ficha,
  formulario: Formulario,
  frase: Frase,
  globos: Globos,
  linea: Linea,
  llamados: Llamados,
  lluvia: Lluvia,
  manzanas: Manzanas,
  papeles: Papeles,
  pasacintas: Pasacintas,
  pastillas: Pastillas,
  relieve: Relieve,
  repetidas: Repetidas,
  senales: Senales,
  siluetas: Siluetas,
  superficies: Superficies,
  termometros: Termometros,
  texto: Texto,
  tiempo: Tiempo,
  union: Union,
};

export const EscenaConBloques = ({escena, estiloDeTitulo}) => (
  <>
    {escena.bloques.map((bloque, posicion) => {
      const {tipo, ...configuracion} = bloque;
      const Bloque = BLOQUES[tipo];
      if (Bloque === undefined) {
        throw new Error(`El bloque «${tipo}» no existe. Los disponibles son: ${Object.keys(BLOQUES).join(', ')}.`);
      }
      return <Bloque key={`${tipo}-${posicion}`} {...configuracion} />;
    })}
    {escena.titulo && <TituloDeEscena texto={escena.titulo} estilo={estiloDeTitulo} />}
  </>
);
