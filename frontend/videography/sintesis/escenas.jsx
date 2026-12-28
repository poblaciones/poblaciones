/** Asocia cada tipo de bloque del guion con su componente. Es la lista completa de recursos que el cliente implementa. */
import React from 'react';
import {Carteles, CifraGrande, Emblema, Ficha, Pastillas, Texto} from '../compartido/reels_de_cartografias/comun/bloques_de_texto';
import {Barras, Columnas, Linea, Repetidas, Superficies, Tiempo} from '../compartido/reels_de_cartografias/comun/bloques_de_graficos';
import {Lluvia, Pasacintas, Termometros, TituloDeEscena} from '../compartido/reels_de_cartografias/comun/bloques_de_dibujo';
import {Altura, AnilloConLeyenda, AntesYDespues, Apilada, Cien, Estaciones, Grilla, Piramide, Posicion, Regla, RotulosDelMapa} from './bloques';

export const BLOQUES = {
  altura: Altura,
  anillo: AnilloConLeyenda,
  antes_y_despues: AntesYDespues,
  apilada: Apilada,
  barras: Barras,
  carteles: Carteles,
  cien: Cien,
  cifra: CifraGrande,
  columnas: Columnas,
  emblema: Emblema,
  estaciones: Estaciones,
  ficha: Ficha,
  grilla: Grilla,
  linea: Linea,
  lluvia: Lluvia,
  pasacintas: Pasacintas,
  pastillas: Pastillas,
  piramide: Piramide,
  posicion: Posicion,
  regla: Regla,
  repetidas: Repetidas,
  rotulos_del_mapa: RotulosDelMapa,
  superficies: Superficies,
  termometros: Termometros,
  texto: Texto,
  tiempo: Tiempo,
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
