/** Tonos de fondo («petroleo», «noche» o «claro»), para que dos piezas seguidas no se vean iguales. */
import {colores, degradado} from './identidad';

export const TONO_PREDETERMINADO = 'petroleo';

const TONOS = {
  petroleo: {
    esClaro: false,
    fondoInterior: degradado('fondo_evento'),
    halo: 'rgba(120, 210, 235, 0.16)',
    fondoDeMapa: 'linear-gradient(90deg, #3f94a4, #2a7096 55%, #154f86)',
    provincia: '#f8fafb',
    bordeDeProvincia: '#bcd5e6',
  },
  noche: {
    esClaro: false,
    fondoInterior: 'linear-gradient(165deg, #02131a, #061f2f 55%, #0a1a35)',
    halo: 'rgba(0, 160, 210, 0.22)',
    fondoDeMapa: 'linear-gradient(165deg, #02131a, #061f2f 55%, #0a1a35)',
    provincia: '#11303f',
    bordeDeProvincia: '#2f6f89',
  },
  claro: {
    esClaro: true,
    fondoInterior: 'linear-gradient(170deg, #f8fafb, #e4f3f9 55%, #c9e6f0)',
    halo: 'rgba(0, 160, 210, 0.12)',
    fondoDeMapa: 'linear-gradient(170deg, #e4f3f9, #bfdfec)',
    provincia: colores.blanco,
    bordeDeProvincia: '#93bfd5',
  },
};

export const tonoDe = (apertura) => {
  let nombre = apertura.tono;
  if (nombre === undefined) {
    nombre = TONO_PREDETERMINADO;
  }
  const tono = TONOS[nombre];
  if (tono === undefined) {
    throw new Error(`El tono «${nombre}» no existe. Los disponibles son: ${Object.keys(TONOS).join(', ')}.`);
  }
  return tono;
};
