/** Composición completa de una síntesis a partir de su guion: fondo, mapa persistente, escenas y subtítulos. */
import React, {useMemo} from 'react';
import {AbsoluteFill, Sequence, useCurrentFrame, useVideoConfig} from 'remotion';
import tokens from '../compartido/recursos/identidad/tokens.json';
import {MarcaDeInteriores} from '../compartido/recursos/comunes/apertura';
import {CierreInstitucional} from '../compartido/recursos/comunes/Cierre';
import {colores, fuente, tramo} from '../compartido/recursos/comunes/identidad';
import {ConPaleta, paletaDeLaPieza} from '../compartido/recursos/comunes/paleta';
import {Subtitulos} from '../compartido/recursos/comunes/Subtitulos';
import {calcularTiempos} from '../compartido/recursos/comunes/tiempos.mjs';
import {ConEscena, ConPieza, Icono} from '../compartido/reels_de_cartografias/comun/nucleo';
import {EscenaConBloques} from './escenas';
import {FondoDeSintesis, trazadoDeFondo} from './fondo';
import {MapaPersistente} from './mapa';
import {ALTURA_DE_SUBTITULO_EN_PORTADA, Portada} from './portadas';

const ALTURA_DE_SUBTITULO = 1455;
const ALTURA_DE_SUBTITULO_EN_CIERRE = 1130;
const ESCENA_VACIA = {bloques: []};

export const tiemposDe = (guion, fps) =>
  calcularTiempos(guion.lineas, tokens.locucion, fps).map((linea) => {
    let escena = ESCENA_VACIA;
    if (guion.escenas[linea.escena] !== undefined) {
      escena = guion.escenas[linea.escena];
    }
    return {...linea, ...escena};
  });

const indiceEn = (escenas, cuadro) => {
  const indice = escenas.findIndex((escena) => cuadro >= escena.desde && cuadro < escena.desde + escena.cuadros);
  if (indice === -1) {
    return escenas.length - 1;
  }
  return indice;
};

/** La voz dice «el municipio» o «el barrio»; el nombre queda siempre a la vista. */
const NombreDelLugar = ({lugar}) => {
  const cuadro = useCurrentFrame();
  return (
    <div style={{position: 'absolute', left: 60, right: 60, top: 1610, display: 'flex', justifyContent: 'center', opacity: tramo(cuadro, 0, 12)}}>
      <div style={{display: 'flex', alignItems: 'center', gap: 18, maxWidth: 960, background: 'rgba(6, 26, 36, 0.62)', borderRadius: 60, padding: '16px 38px 16px 28px', fontFamily: fuente, color: colores.blanco}}>
        <Icono nombre="map-pin" tamano={50} color={colores.amarillo} />
        <div style={{fontSize: 42, fontWeight: 700, lineHeight: 1.12}}>
          {lugar.nombre}
          {' '}
          <span style={{display: 'inline-block', fontWeight: 400, opacity: 0.85}}>{lugar.contexto}</span>
        </div>
      </div>
    </div>
  );
};

const Contenido = ({linea, guion}) => {
  if (linea.escena === 'portada') {
    return (
      <>
        <Portada />
        <MarcaDeInteriores />
      </>
    );
  }
  if (linea.escena === 'cierre') {
    return <CierreInstitucional notas={[guion.fuente]} />;
  }
  return (
    <>
      <MarcaDeInteriores />
      <EscenaConBloques escena={linea} estiloDeTitulo={guion.estilo.titulos} />
      <NombreDelLugar lugar={guion.lugar} />
    </>
  );
};

const alturaDelSubtitulo = (escena) => {
  if (escena === 'portada') {
    return ALTURA_DE_SUBTITULO_EN_PORTADA;
  }
  if (escena === 'cierre') {
    return ALTURA_DE_SUBTITULO_EN_CIERRE;
  }
  return ALTURA_DE_SUBTITULO;
};

const Linea = ({linea, guion, conSubtitulos}) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  return (
    <ConEscena value={linea}>
      <Contenido linea={linea} guion={guion} />
      {conSubtitulos && (
        <Subtitulos
          texto={linea.texto}
          palabras={linea.palabras}
          segundo={cuadro / fps}
          avance={cuadro / linea.cuadrosHablados}
          centroVertical={alturaDelSubtitulo(linea.escena)}
          cuadrosConSubtitulo={linea.cuadrosConSubtitulo}
          conRecuadro={false}
        />
      )}
    </ConEscena>
  );
};

export const Sintesis = ({guion, escenas, conSubtitulos}) => {
  const cuadro = useCurrentFrame();
  const paleta = useMemo(() => paletaDeLaPieza(guion.estilo.paleta, guion.id), [guion]);
  const trazado = useMemo(() => trazadoDeFondo(guion.mapa.anillos), [guion]);
  return (
    <ConPaleta paleta={paleta}>
      <ConPieza value={guion}>
        <AbsoluteFill style={{background: '#05222e', overflow: 'hidden'}}>
          <FondoDeSintesis color={guion.estilo.color} trazado={trazado} />
          <MapaPersistente escenas={escenas} indice={indiceEn(escenas, cuadro)} />
          {escenas.map((linea) => (
            <Sequence key={linea.escena} from={linea.desde} durationInFrames={linea.cuadros}>
              <Linea linea={linea} guion={guion} conSubtitulos={conSubtitulos} />
            </Sequence>
          ))}
        </AbsoluteFill>
      </ConPieza>
    </ConPaleta>
  );
};
