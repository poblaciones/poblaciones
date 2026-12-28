import React from 'react';
import {Img, spring, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import {PuntosArgentina} from './PuntosArgentina';
import {TextoEfecto} from './TextoEfecto';
import {CUERPOS, MarcaDelProyecto, PieInstitucional, colores, degradado, fuente, tramo} from './identidad';
import {contacto, direccion, puntosArgentinaEnElCierre, redes, tieneRedes} from './proyecto';
import {PieOla} from './apertura';

const RenglonDeRed = ({iconos, ruta, desde}) => {
  const cuadro = useCurrentFrame();
  const {fps} = useVideoConfig();
  const entrada = spring({frame: cuadro - desde, fps, config: {damping: 13}});
  return (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 16,
        marginTop: 24,
        opacity: Math.min(entrada * 1.5, 1),
        transform: `translateX(${(1 - entrada) * -600}px)`,
      }}
    >
      {iconos.map((icono) => (
        <Img key={icono.archivo} src={staticFile(icono.archivo)} style={{width: icono.ancho}} />
      ))}
      <span style={{fontSize: 62, fontWeight: 700}}>{ruta}</span>
    </div>
  );
};

const EmblemaDeCierre = ({cuadro}) => {
  if (puntosArgentinaEnElCierre) {
    return <PuntosArgentina alto={200} progreso={tramo(cuadro, 0, 30)} color={colores.blanco} />;
  }
  return (
    <div style={{opacity: tramo(cuadro, 0, 20)}}>
      <MarcaDelProyecto alto={160} />
    </div>
  );
};

const ESTILO_DE_TARJETA = {
  position: 'absolute',
  top: 665,
  left: 90,
  width: 900,
  height: 340,
  paddingTop: 28,
  boxSizing: 'border-box',
  borderRadius: 32,
  background: degradado('tarjeta'),
  fontFamily: fuente,
  color: colores.blanco,
  textAlign: 'center',
};

const TarjetaDeContacto = () => {
  if (tieneRedes) {
    return (
      <div style={ESTILO_DE_TARJETA}>
        <div style={{fontSize: 56, fontWeight: 800}}>SEGUINOS EN REDES</div>
        {redes.map((red, indice) => (
          <RenglonDeRed
            key={red.texto}
            iconos={red.iconos.map((archivo) => ({archivo, ancho: red.ancho_de_icono}))}
            ruta={red.texto}
            desde={14 + indice * 8}
          />
        ))}
      </div>
    );
  }
  if (contacto) {
    return (
      <div style={{...ESTILO_DE_TARJETA, paddingTop: 90}}>
        <div style={{fontSize: 56, fontWeight: 800}}>CONTACTO</div>
        <div style={{fontSize: 52, marginTop: 30}}>{contacto}</div>
      </div>
    );
  }
  return null;
};

/**
 * Cierre de todos los videos: llamado, dirección, redes o contacto, instituciones y letra legal.
 * Lo institucional sale de la identidad del proyecto: con redes, la tarjeta invita a seguirlas; sin redes y con contacto,
 * muestra el contacto; sin ninguno de los dos, no hay tarjeta. La dirección, si el video no la indica, es la del proyecto.
 * Ocupa toda la pantalla: la marca de las escenas intermedias se oculta y el subtítulo va en y = 1120.
 * Con «ola», las instituciones van en la ola del pie y la letra legal sube.
 */
export const CierreInstitucional = ({direccionWeb = direccion, notas, ola = false}) => {
  const cuadro = useCurrentFrame();
  let arribaDeLasNotas = 1365;
  if (ola) {
    arribaDeLasNotas = 1230;
  }
  return (
    <>
      <div style={{position: 'absolute', top: 225, left: 0, right: 0, display: 'flex', justifyContent: 'center'}}>
        <EmblemaDeCierre cuadro={cuadro} />
      </div>
      <TextoEfecto texto="MÁS INFORMACIÓN" arriba={450} cuerpo={60} retraso={4} />
      <div
        style={{
          position: 'absolute',
          top: 540,
          left: 0,
          right: 0,
          textAlign: 'center',
          fontFamily: fuente,
          fontSize: 60,
          color: colores.blanco,
          opacity: tramo(cuadro, 12, 24),
        }}
      >
        {direccionWeb}
      </div>
      <TarjetaDeContacto />
      <div style={{opacity: tramo(cuadro, 18, 36)}}>
        {ola && <PieOla />}
        {!ola && <PieInstitucional arriba={1220} />}
      </div>
      <div
        style={{
          position: 'absolute',
          left: 30,
          right: 30,
          top: arribaDeLasNotas,
          textAlign: 'center',
          fontFamily: fuente,
          fontSize: CUERPOS.legal,
          lineHeight: 1.35,
          color: colores.blanco,
          opacity: 0.85,
        }}
      >
        {notas.map((nota) => (
          <div key={nota}>{nota}</div>
        ))}
      </div>
    </>
  );
};
