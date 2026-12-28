/**
 * Estilos de apertura (carátula) de los videos cortos. Cada video los elige en guion.json:
 *   "apertura": {"fondo": "foto" | "mapa" | "foto_aclarada", "titular": "centrado", "ola": true | false}
 * La marca va arriba y chica en la carátula y en las escenas intermedias; el cierre muestra las instituciones y las redes.
 */
import React from 'react';
import {AbsoluteFill, Img, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import tokens from '../identidad/tokens.json';
import provincias from '../geografia/provincias.json';
import {MapaPuntos, proyectar} from './MapaPuntos';
import {AlPie} from './formato';
import {Forma, MarcaDelProyecto, colores, degradado, fuente, tramo} from './identidad';
import {logosEnLaOla, todosLosLogosInstitucionales} from './proyecto';
import {TONO_PREDETERMINADO, tonoDe} from './tonos';

// La marca ocupa la cabecera, que el contenido de las escenas intermedias respeta: ya no hay que subirlo.
export const SUBIDA_DE_INTERIORES = 0;
const {arriba_de_marca: ARRIBA_DE_MARCA} = tokens.video_vertical;
// Proporción propia del trazado de la ola: no se estira.
const ALTO_DE_LA_OLA = Math.round((1080 * 151.48) / 810);
// Posiciones tomadas de la pieza de referencia, medidas desde el borde inferior.
const MARCA_EN_LA_OLA = {izquierda: 74, abajo: 24, alto: 122};

const CUADROS_DE_SALIDA = 12;
// Ancho medio de una mayúscula de Open Sans 800, en proporción al cuerpo.
const ANCHO_DE_MAYUSCULA = 0.69;
const CUADROS_ENTRE_RENGLONES = 7;
const PAIS_DE_FONDO = {longitud: -64.3, latitud: -38.4, x: 790, y: 1040, escala: 54};

export const esClara = (apertura) => apertura.fondo === 'foto_aclarada' || tonoDe(apertura).esClaro;
// Sobre un fondo claro el subtítulo blanco no se lee sin recuadro.
export const llevaRecuadro = (apertura) => apertura.fondo !== 'foto';

const colorDeMarca = (claro) => {
  if (claro) {
    return colores.oscuro;
  }
  return colores.blanco;
};

const FotoACuadro = ({imagen, filtro, opacidad = 1}) => {
  const cuadro = useCurrentFrame();
  return (
    <Img
      src={staticFile(imagen)}
      style={{
        position: 'absolute',
        width: '100%',
        height: '100%',
        objectFit: 'cover',
        filter: filtro,
        opacity: opacidad,
        transform: `scale(${1.04 + cuadro * 0.0003})`,
      }}
    />
  );
};

const contorno = (anillo, vista) =>
  anillo.map((punto) => proyectar(punto, vista).join(',')).join(' ');

export const MapaDeFondo = ({capas, vista = PAIS_DE_FONDO, ancho = 1080, alto = 1920, tono = tonoDe({tono: TONO_PREDETERMINADO})}) => (
  <AbsoluteFill style={{background: tono.fondoDeMapa}}>
    <svg width={ancho} height={alto}>
      {Object.entries(provincias).map(([codigo, provincia]) =>
        provincia.anillos.map((anillo, indice) => (
          <polygon key={`${codigo}-${indice}`} points={contorno(anillo, vista)} fill={tono.provincia} stroke={tono.bordeDeProvincia} strokeWidth={2} />
        )),
      )}
    </svg>
    <MapaPuntos capas={capas} vista={vista} ancho={ancho} alto={alto} />
  </AbsoluteFill>
);

export const FondoAclarado = ({imagen, filtro = 'grayscale(1) brightness(1.25)', opacidad = 0.32}) => (
  <AbsoluteFill style={{background: '#eaf6fa'}}>
    {imagen && <FotoACuadro imagen={imagen} filtro={filtro} opacidad={opacidad} />}
    <AbsoluteFill style={{background: 'rgba(0, 160, 210, 0.07)'}} />
  </AbsoluteFill>
);

const FondoConFoto = ({imagen}) => (
  <AbsoluteFill style={{background: degradado('fondo_evento')}}>
    {imagen && <FotoACuadro imagen={imagen} />}
    <AbsoluteFill
      style={{
        background: 'linear-gradient(180deg, rgba(24,52,52,0.45), rgba(24,52,52,0.12) 45%, rgba(24,52,52,0.62))',
      }}
    />
  </AbsoluteFill>
);

const Fondo = ({apertura, imagen, capas}) => {
  if (apertura.fondo === 'mapa') {
    return <MapaDeFondo capas={capas} tono={tonoDe(apertura)} />;
  }
  if (apertura.fondo === 'foto_aclarada') {
    return <FondoAclarado imagen={imagen} />;
  }
  return <FondoConFoto imagen={imagen} />;
};

/** Fondo de la carátula. Se mantiene durante la primera escena y se funde al empezar la segunda. */
export const FondoDeApertura = ({apertura, imagen, fin, capas = []}) => {
  const cuadro = useCurrentFrame();
  if (cuadro >= fin + CUADROS_DE_SALIDA) {
    return null;
  }
  return (
    <AbsoluteFill style={{opacity: 1 - tramo(cuadro, fin, fin + CUADROS_DE_SALIDA)}}>
      <Fondo apertura={apertura} imagen={imagen} capas={capas} />
    </AbsoluteFill>
  );
};

/** La foto de la carátula acompaña, muy tenue, el resto del video. */
export const FotoSostenida = ({apertura, imagen}) => {
  if (apertura.fondo === 'mapa' || !imagen) {
    return null;
  }
  return <FotoACuadro imagen={imagen} filtro="grayscale(1)" opacidad={0.16} />;
};

// Ancho medio de una letra de Archivo Black, relativo al cuerpo.
const ANCHO_DE_LETRA_DE_ETIQUETA = 0.61;
const CUERPO_MAXIMO_DE_ETIQUETA = 64;
const ANCHO_DE_ETIQUETA = 870;

const Etiqueta = ({texto, arriba, claro, acento}) => {
  const cuadro = useCurrentFrame();
  // En dos renglones pisaría el titular: se achica para que entre en uno.
  const cuerpoQueCabe = Math.floor(ANCHO_DE_ETIQUETA / (texto.length * ANCHO_DE_LETRA_DE_ETIQUETA));
  const cuerpo = Math.min(CUERPO_MAXIMO_DE_ETIQUETA, cuerpoQueCabe);
  let color = acento;
  // La sombra sostiene la etiqueta cuando detrás pasa la silueta clara del mapa.
  let sombra = '0 3px 14px rgba(10, 28, 38, 0.9)';
  if (claro) {
    color = colores.oscuro;
    sombra = 'none';
  }
  return (
    <div
      style={{
        position: 'absolute',
        left: 96,
        top: arriba,
        fontFamily: "'Archivo Black', sans-serif",
        fontSize: cuerpo,
        whiteSpace: 'nowrap',
        color,
        textShadow: sombra,
        opacity: tramo(cuadro, 2, 14),
      }}
    >
      {texto}
    </div>
  );
};

const cuerpoQueEntra = (renglones, cuerpoMaximo, anchoDisponible) => {
  const letras = Math.max(...renglones.map((renglon) => renglon.length));
  return Math.min(cuerpoMaximo, Math.floor(anchoDisponible / (letras * ANCHO_DE_MAYUSCULA)));
};

const useEntrada = (retraso) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  return spring({frame: cuadro - retraso, fps, config: {damping: 13, mass: 0.7}});
};

const RenglonPincelado = ({texto, cuerpo, claro, retraso}) => {
  const entrada = useEntrada(retraso);
  let colorDeFranja = colores.blanco_roto;
  let colorDeTexto = colores.oscuro;
  if (claro) {
    colorDeFranja = colores.oscuro;
    colorDeTexto = colores.blanco;
  }
  return (
    <div style={{display: 'flex', justifyContent: 'center', height: cuerpo * 1.48}}>
      <div
        style={{
          position: 'relative',
          padding: '0 70px',
          opacity: Math.min(entrada * 1.5, 1),
          transform: `scale(${0.6 + entrada * 0.4})`,
        }}
      >
        <Forma nombre="franja_titulo" color={colorDeFranja} estilo={{left: 0, top: 0, width: '100%', height: '100%'}} />
        <div
          style={{
            position: 'relative',
            fontFamily: fuente,
            fontWeight: 800,
            fontSize: cuerpo,
            lineHeight: `${cuerpo * 1.34}px`,
            whiteSpace: 'nowrap',
            textTransform: 'uppercase',
            color: colorDeTexto,
          }}
        >
          {texto}
        </div>
      </div>
    </div>
  );
};

const TitularCentrado = ({renglones, arriba, cuerpoMaximo, claro}) => {
  const cuerpo = cuerpoQueEntra(renglones, cuerpoMaximo, 860);
  return (
    <div style={{position: 'absolute', top: arriba, left: 0, right: 0}}>
      {renglones.map((renglon, posicion) => (
        <RenglonPincelado
          key={renglon}
          texto={renglon}
          cuerpo={cuerpo}
          claro={claro}
          retraso={6 + posicion * CUADROS_ENTRE_RENGLONES}
        />
      ))}
    </div>
  );
};

/** La etiqueta va suelta, encima del titular. */
export const TituloDeApertura = ({apertura, etiqueta, renglones, arriba, cuerpoMaximo = 120, acento = colores.amarillo}) => {
  const claro = esClara(apertura);
  return (
    <>
      {etiqueta && <Etiqueta texto={etiqueta} arriba={arriba - 110} claro={claro} acento={acento} />}
      <TitularCentrado renglones={renglones} arriba={arriba} cuerpoMaximo={cuerpoMaximo} claro={claro} />
    </>
  );
};

const MarcaALaIzquierda = ({alto, arriba, color}) => (
  <div style={{position: 'absolute', left: 70, top: arriba}}>
    <MarcaDelProyecto alto={alto} color={color} />
  </div>
);

export const PieOla = () => (
  <AlPie>
    <Forma
      nombre="onda_pie"
      color={colores.principal}
      estilo={{left: 0, bottom: 0, width: 1080, height: ALTO_DE_LA_OLA}}
    />
    <div style={{position: 'absolute', left: MARCA_EN_LA_OLA.izquierda, bottom: MARCA_EN_LA_OLA.abajo}}>
      <MarcaDelProyecto alto={MARCA_EN_LA_OLA.alto} />
    </div>
    <LogosEnLaOla />
  </AlPie>
);

// Con posiciones medidas en identidad.json («logos_en_la_ola») se respetan; si no, los logos institucionales van en fila a la derecha.
const LogosEnLaOla = () => {
  if (logosEnLaOla.length > 0) {
    return (
      <>
        {logosEnLaOla.map((logo) => (
          <Img
            key={logo.archivo}
            src={staticFile(logo.archivo)}
            style={{position: 'absolute', left: logo.izquierda, bottom: logo.abajo, width: logo.ancho}}
          />
        ))}
      </>
    );
  }
  return (
    <div style={{position: 'absolute', right: 70, bottom: 45, display: 'flex', alignItems: 'flex-end', gap: 30}}>
      {todosLosLogosInstitucionales.map((logo) => (
        <Img key={logo.archivo} src={staticFile(logo.archivo)} style={{width: logo.ancho}} />
      ))}
    </div>
  );
};

// En el fondo de mapa la silueta pasa por detrás de la marca: la separa una sombra, sin recuadro.
const MarcaSobreMapa = ({apertura}) => {
  let color = colores.blanco;
  let sombra = 'drop-shadow(0 2px 12px rgba(0, 0, 0, 0.6))';
  if (tonoDe(apertura).esClaro) {
    color = colores.oscuro;
    sombra = 'drop-shadow(0 0 14px rgba(255, 255, 255, 0.95))';
  }
  return (
    <div style={{position: 'absolute', left: 70, top: ARRIBA_DE_MARCA, filter: sombra}}>
      <MarcaDelProyecto alto={tokens.video_vertical.alto_marca_caratula} color={color} />
    </div>
  );
};

const MarcaDeCaratula = ({apertura}) => {
  if (apertura.fondo === 'mapa') {
    return <MarcaSobreMapa apertura={apertura} />;
  }
  return (
    <MarcaALaIzquierda
      alto={tokens.video_vertical.alto_marca_caratula}
      arriba={ARRIBA_DE_MARCA}
      color={colorDeMarca(esClara(apertura))}
    />
  );
};

/** Marca de la carátula, arriba; cuando la pieza lleva ola, el pie lleva las instituciones y la marca va dentro de la ola. */
export const PieDeApertura = ({apertura}) => {
  if (apertura.ola) {
    return <PieOla />;
  }
  return <MarcaDeCaratula apertura={apertura} />;
};

export const MarcaDeInteriores = ({color = colores.blanco}) => (
  <MarcaALaIzquierda alto={tokens.video_vertical.alto_marca_interiores} arriba={ARRIBA_DE_MARCA} color={color} />
);

export const Elevado = ({children}) => (
  <AbsoluteFill style={{transform: `translateY(${-SUBIDA_DE_INTERIORES}px)`}}>{children}</AbsoluteFill>
);
