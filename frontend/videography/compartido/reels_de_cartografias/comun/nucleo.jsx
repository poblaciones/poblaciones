/** Contexto, colores, tiempos y entradas que comparten los bloques de los reels de cartografías. */
import React, {createContext, useContext} from 'react';
import {spring, useCurrentFrame, useVideoConfig} from 'remotion';
import {colores, fuente} from '../../recursos/comunes/identidad';
import {conMiles} from '../../recursos/comunes/TextoEfecto';
import {useAcento} from '../../recursos/comunes/paleta';
import {cuadroDe} from '../../recursos/dato/piezas';
import iconos from './iconos.json';

export const FUENTE_DE_ETIQUETA = "'Archivo Black', sans-serif";
export const PANEL_OSCURO = 'rgba(8, 26, 36, 0.86)';
export const TINTA = '#17323d';

const PiezaContext = createContext(null);
export const ConPieza = PiezaContext.Provider;
export const usePieza = () => useContext(PiezaContext);

const EscenaContext = createContext(null);
export const ConEscena = EscenaContext.Provider;
export const useLinea = () => useContext(EscenaContext);

/** Colores por nombre: «a0», «a1» y «a2» son los de la paleta del video. */
export const useColor = () => {
  const acentos = [useAcento(0), useAcento(1), useAcento(2)];
  const porNombre = {
    a0: acentos[0],
    a1: acentos[1],
    a2: acentos[2],
    amarillo: colores.amarillo,
    celeste: colores.principal,
    petroleo: colores.oscuro,
    blanco: colores.blanco,
    gris: 'rgba(255, 255, 255, 0.28)',
    coral: '#ff8a65',
  };
  return (nombre) => {
    if (!(nombre in porNombre)) {
      throw new Error(`El color «${nombre}» no existe. Los disponibles son: ${Object.keys(porNombre).join(', ')}.`);
    }
    return porNombre[nombre];
  };
};

const ORDEN_DE_COLORES = ['a0', 'amarillo', 'a1', 'a2', 'celeste', 'blanco'];

export const colorEnOrden = (item, posicion) => {
  if (item.color !== undefined) {
    return item.color;
  }
  return ORDEN_DE_COLORES[posicion % ORDEN_DE_COLORES.length];
};

const PRIMER_ITEM = 6;
const PARTE_DE_LA_LINEA = 0.72;
const INTERVALO_MAXIMO = 34;
// Lo que se nombra al final de la línea se adelanta para que alcance a verse.
const LIMITE_DE_ENTRADA = 0.74;
// El primer ítem no espera a que la voz lo nombre: la escena quedaría vacía.
const SEGUNDOS_SIN_CONTENIDO = 0.8;

const cuandoSeDice = (linea, fragmento, fps) =>
  Math.round(Math.min(Math.max(cuadroDe(linea, fragmento, fps) - 4, 2), linea.cuadrosHablados * LIMITE_DE_ENTRADA));

/** Cuadro en que entra cada ítem: cuando la voz dice su «cuando» o, sin él, repartidos a lo largo de la línea. */
export const useMomentos = (items) => {
  const linea = useLinea();
  const {fps} = useVideoConfig();
  const intervalo = Math.min((linea.cuadrosHablados * PARTE_DE_LA_LINEA) / items.length, INTERVALO_MAXIMO);
  return items.map((item, posicion) => {
    if (item.cuando !== undefined) {
      const nombrado = cuandoSeDice(linea, item.cuando, fps);
      if (posicion === 0) {
        return Math.min(nombrado, Math.round(SEGUNDOS_SIN_CONTENIDO * fps));
      }
      return nombrado;
    }
    return Math.round(PRIMER_ITEM + posicion * intervalo);
  });
};

/** Para listas leídas de arriba hacia abajo: si la voz las nombra en otro orden, entran igual en el de la lista. */
export const useMomentosEnOrden = (items) => [...useMomentos(items)].sort((uno, otro) => uno - otro);

export const useMomento = (cuando, predeterminado) => {
  const linea = useLinea();
  const {fps} = useVideoConfig();
  if (cuando === undefined) {
    return predeterminado;
  }
  return cuandoSeDice(linea, cuando, fps);
};

export const useEntrada = (desde = 0, rebote = 14) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  return spring({frame: cuadro - desde, fps, config: {damping: rebote, mass: 0.7}});
};

const ORIGENES = {
  izquierda: [-1000, 0],
  derecha: [1000, 0],
  abajo: [0, 240],
  arriba: [0, -240],
  // Para textos cercanos al subtítulo, que no deben cruzarlo al entrar.
  cerca: [0, 36],
  centro: [0, 0],
};

/** Caja que entra desde un lado y queda suspendida con un balanceo leve. */
export const Entra = ({desde = 0, origen = 'abajo', x = 0, y = 0, ancho, giro = 0, flota = 6, estilo, children}) => {
  const cuadro = useCurrentFrame();
  const entrada = useEntrada(desde);
  if (cuadro < desde) {
    return null;
  }
  const [dx, dy] = ORIGENES[origen];
  let escala = 1;
  if (origen === 'centro') {
    escala = 0.4 + entrada * 0.6;
  }
  const balanceo = Math.sin((cuadro + x + y) / 22) * flota;
  return (
    <div
      style={{
        position: 'absolute',
        left: x,
        top: y,
        width: ancho,
        opacity: Math.min(Math.max(entrada * 1.6, 0), 1),
        transform: `translate(${dx * (1 - entrada)}px, ${dy * (1 - entrada) + balanceo}px) rotate(${giro}deg) scale(${escala})`,
        fontFamily: fuente,
        color: colores.blanco,
        ...estilo,
      }}
    >
      {children}
    </div>
  );
};

export const Icono = ({nombre, tamano, color = 'currentColor', grosor = 2, relleno = 'none', estilo}) => {
  const trazos = iconos.trazos[nombre];
  if (trazos === undefined) {
    throw new Error(`El ícono «${nombre}» no está en iconos.json.`);
  }
  return (
    <svg
      viewBox="0 0 24 24"
      width={tamano}
      height={tamano}
      fill={relleno}
      stroke={color}
      strokeWidth={grosor}
      strokeLinecap="round"
      strokeLinejoin="round"
      style={{display: 'block', flexShrink: 0, ...estilo}}
      dangerouslySetInnerHTML={{__html: trazos}}
    />
  );
};

export const IconoEnCirculo = ({nombre, diametro, fondo, trazo = TINTA}) => (
  <div
    style={{
      width: diametro,
      height: diametro,
      flexShrink: 0,
      borderRadius: '50%',
      background: fondo,
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      boxShadow: '0 12px 28px rgba(0, 0, 0, 0.32)',
    }}
  >
    <Icono nombre={nombre} tamano={diametro * 0.58} color={trazo} grosor={2.1} />
  </div>
);

export const escribir = (valor, decimales = 0) => {
  const [entero, fraccion] = Math.abs(valor).toFixed(decimales).split('.');
  let texto = conMiles(entero);
  if (fraccion !== undefined) {
    texto = `${texto},${fraccion}`;
  }
  if (valor < 0) {
    texto = `−${texto}`;
  }
  return texto;
};
