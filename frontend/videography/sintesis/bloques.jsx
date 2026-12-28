/** Bloques propios de las síntesis. Los demás son los de los reels de cartografías, sin cambios. */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import {colores, tramo} from '../compartido/recursos/comunes/identidad';
import {
  Entra,
  FUENTE_DE_ETIQUETA,
  Icono,
  IconoEnCirculo,
  PANEL_OSCURO,
  escribir,
  useColor,
  usePieza,
} from '../compartido/reels_de_cartografias/comun/nucleo';
import {Anillo} from '../compartido/reels_de_cartografias/comun/bloques_de_graficos';
import {NumeroQueCrece} from '../compartido/reels_de_cartografias/comun/bloques_de_texto';
import {centroDe, proyectar, vistaDe} from './geografia';

const SOMBRA = '0 3px 14px rgba(0,0,0,0.65)';
const FUENTE = "'Open Sans Variable', sans-serif";

const ALTO_DE_ROTULO = 150;
const LIMITES_DE_ROTULOS = {arriba: 430, abajo: 1340};

/** Reparte los rótulos en dos columnas, a los costados del mapa, a la altura de su punto y sin que se pisen. */
const ubicarRotulos = (items, vista, graficos) => {
  const conPunto = items.map((item) => {
    const [x, y] = proyectar(centroDe(graficos.partes[item.clave]), vista);
    return {...item, xDelPunto: x, yDelPunto: y};
  });
  const deIzquierdaADerecha = [...conPunto].sort((uno, otro) => uno.xDelPunto - otro.xDelPunto);
  const mitad = Math.floor(deIzquierdaADerecha.length / 2);
  const columnas = [deIzquierdaADerecha.slice(0, mitad), deIzquierdaADerecha.slice(mitad)];
  const ubicados = [];
  columnas.forEach((columna, lado) => {
    const deArribaAAbajo = [...columna].sort((uno, otro) => uno.yDelPunto - otro.yDelPunto);
    let piso = LIMITES_DE_ROTULOS.arriba;
    deArribaAAbajo.forEach((item, posicion) => {
      const restantes = deArribaAAbajo.length - posicion;
      const techo = LIMITES_DE_ROTULOS.abajo - restantes * (ALTO_DE_ROTULO + 24);
      const y = Math.min(Math.max(item.yDelPunto - ALTO_DE_ROTULO / 2, piso), techo);
      piso = y + ALTO_DE_ROTULO + 24;
      ubicados.push({...item, lado, y});
    });
  });
  return ubicados;
};

/** Rótulos con nombre y valor, unidos por una línea a las partes del lugar que se señalan en el mapa. */
export const RotulosDelMapa = ({vista, items, desde = 34}) => {
  const cuadro = useCurrentFrame();
  const guion = usePieza();
  const color = useColor();
  const camara = vistaDe(vista, guion.mapa);
  return ubicarRotulos(items, camara, guion.graficos).map((item, posicion) => {
    const inicio = desde + posicion * 12;
    const avance = tramo(cuadro, inicio, inicio + 12);
    const tono = color(item.color);
    const ancho = Math.min(Math.max(250, 90 + item.nombre.length * 22), 440);
    let x = 40;
    let xDeUnion = 40 + ancho;
    if (item.lado === 1) {
      x = 1040 - ancho;
      xDeUnion = 1040 - ancho;
    }
    return (
      <React.Fragment key={item.clave}>
        <svg width={1080} height={1920} style={{position: 'absolute'}}>
          <line
            x1={item.xDelPunto}
            y1={item.yDelPunto}
            x2={item.xDelPunto + (xDeUnion - item.xDelPunto) * avance}
            y2={item.yDelPunto + (item.y + ALTO_DE_ROTULO / 2 - item.yDelPunto) * avance}
            stroke="#ffffff"
            strokeWidth={5}
          />
          <circle cx={item.xDelPunto} cy={item.yDelPunto} r={13 * avance} fill={tono} stroke="#ffffff" strokeWidth={5} />
        </svg>
        <Entra desde={inicio + 6} origen="centro" x={x} y={item.y} ancho={ancho} flota={3} estilo={{background: PANEL_OSCURO, border: `4px solid ${tono}`, borderRadius: 22, padding: '10px 20px', boxSizing: 'border-box'}}>
          <div style={{fontSize: 40, fontWeight: 700, lineHeight: 1.12}}>{item.nombre}</div>
          <div style={{fontSize: 56, fontWeight: 800, color: tono, lineHeight: 1.12}}>{item.texto}</div>
        </Entra>
      </React.Fragment>
    );
  });
};

const azar = (indice) => {
  const valor = Math.sin(indice * 78.233 + 1.7) * 43758.5453;
  return valor - Math.floor(valor);
};

/** Cada punto es un lugar del mismo tipo, ubicado según su valor; el de la síntesis queda señalado. */
export const Posicion = ({valores, propio, texto, nombre, rotulo, minimo, maximo, textoMinimo, textoMaximo, referencia, y = 860}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const x = 110;
  const ancho = 860;
  const enEje = (valor) => x + ((Math.min(Math.max(valor, minimo), maximo) - minimo) / (maximo - minimo)) * ancho;
  const recorrido = tramo(cuadro, 24, 62);
  const xPropio = enEje(minimo + (propio - minimo) * recorrido);
  const izquierdaDelRotulo = Math.min(Math.max(xPropio - 230, 40), 1040 - 460);
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <line x1={x - 30} x2={x - 30 + (ancho + 60) * tramo(cuadro, 0, 16)} y1={y + 150} y2={y + 150} stroke="rgba(255,255,255,0.7)" strokeWidth={5} />
        {valores.map((valor, indice) => {
          const aparicion = tramo(cuadro, 6 + azar(indice) * 22, 14 + azar(indice) * 22);
          return <circle key={indice} cx={enEje(valor)} cy={y - 100 + azar(indice + 500) * 210} r={11 * aparicion} fill={color('a0')} opacity={0.5} />;
        })}
        {referencia !== undefined && (
          <g opacity={tramo(cuadro, 30, 42)}>
            <line x1={enEje(referencia.valor)} x2={enEje(referencia.valor)} y1={y - 130} y2={y + 150} stroke="#ffffff" strokeWidth={5} strokeDasharray="12 12" />
          </g>
        )}
        <line x1={xPropio} x2={xPropio} y1={y - 170} y2={y + 150} stroke={colores.amarillo} strokeWidth={8} opacity={recorrido} />
        <circle cx={xPropio} cy={y} r={27 * Math.min(recorrido * 3, 1)} fill={colores.amarillo} stroke="#ffffff" strokeWidth={7} />
      </svg>
      <Entra desde={24} origen="cerca" x={izquierdaDelRotulo} y={y - 345} ancho={460} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <div style={{fontSize: 44, fontWeight: 700, lineHeight: 1.12}}>{nombre}</div>
        <div style={{fontSize: 92, fontWeight: 800, color: colores.amarillo, lineHeight: 1.1}}>{texto}</div>
      </Entra>
      <Entra desde={10} origen="cerca" x={x - 60} y={y + 170} ancho={ancho + 120} flota={0} estilo={{display: 'flex', justifyContent: 'space-between', fontFamily: FUENTE_DE_ETIQUETA, fontSize: 42, textShadow: SOMBRA}}>
        <span>{textoMinimo}</span>
        <span>{textoMaximo}</span>
      </Entra>
      {referencia !== undefined && (
        <Entra desde={34} origen="cerca" x={Math.min(Math.max(enEje(referencia.valor) - 220, 40), 600)} y={y + 236} ancho={440} flota={0} estilo={{textAlign: 'center', fontSize: 42, fontWeight: 700, lineHeight: 1.15, textShadow: SOMBRA}}>
          {referencia.texto}
        </Entra>
      )}
      <Entra desde={20} origen="cerca" x={90} y={y + 350} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>
        {rotulo}
      </Entra>
    </>
  );
};

/** Una misma medida en tres ámbitos, sobre una regla común. */
export const Regla = ({items, maximo, sufijo = '', decimales = 1, y = 560, nota}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const x = 100;
  const ancho = 880;
  const separacion = 235;
  return (
    <>
      {items.map((item, posicion) => {
        const inicio = 6 + posicion * 14;
        const avance = tramo(cuadro, inicio, inicio + 30);
        const tono = color(item.color);
        const arriba = y + posicion * separacion;
        const punta = x + (item.valor / maximo) * ancho * avance;
        return (
          <div key={item.rotulo} style={{opacity: Math.min(avance * 5, 1), color: colores.blanco, fontFamily: FUENTE}}>
            <div style={{position: 'absolute', left: x, top: arriba - 74, fontSize: 48, fontWeight: 700, textShadow: SOMBRA}}>{item.rotulo}</div>
            <div style={{position: 'absolute', left: x, top: arriba + 28, width: ancho, height: 10, borderRadius: 5, background: 'rgba(255,255,255,0.25)'}} />
            <div style={{position: 'absolute', left: x, top: arriba + 28, width: punta - x, height: 10, borderRadius: 5, background: tono}} />
            <div style={{position: 'absolute', left: punta - 34, top: arriba, width: 68, height: 68, borderRadius: '50%', background: tono, border: '7px solid #ffffff', boxSizing: 'border-box', boxShadow: '0 10px 24px rgba(0,0,0,0.35)'}} />
            <div style={{position: 'absolute', left: x, width: ancho, top: arriba - 96, textAlign: 'right', fontSize: 74, fontWeight: 800, textShadow: SOMBRA}}>
              <NumeroQueCrece valor={item.valor} decimales={decimales} desde={inicio} duracion={30} sufijo={sufijo} />
            </div>
          </div>
        );
      })}
      {nota && (
        <Entra desde={26} origen="cerca" x={90} y={y + items.length * separacion - 60} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>
          {nota}
        </Entra>
      )}
    </>
  );
};

/** Pirámide de población: varones a la izquierda y mujeres a la derecha, un renglón por grupo de edad. */
export const Piramide = ({grupos, nota, y = 470, alto = 660}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const maximo = Math.max(...grupos.flatMap((grupo) => [grupo.varones, grupo.mujeres]));
  const paso = alto / grupos.length;
  const largo = 370;
  return (
    <>
      <Entra desde={4} origen="cerca" x={60} y={y - 20} ancho={960} flota={0} estilo={{display: 'flex', justifyContent: 'space-between', padding: '0 120px', boxSizing: 'border-box', fontSize: 46, fontWeight: 800, textShadow: SOMBRA}}>
        <span style={{color: color('a1')}}>Varones</span>
        <span style={{color: color('amarillo')}}>Mujeres</span>
      </Entra>
      {grupos.map((grupo, posicion) => {
        const inicio = 8 + (grupos.length - posicion) * 5;
        const avance = tramo(cuadro, inicio, inicio + 24);
        const arriba = y + 60 + posicion * paso;
        const varones = (grupo.varones / maximo) * largo * avance;
        const mujeres = (grupo.mujeres / maximo) * largo * avance;
        return (
          <div key={grupo.rotulo} style={{color: colores.blanco, fontFamily: FUENTE, opacity: Math.min(avance * 4, 1)}}>
            <div style={{position: 'absolute', left: 440 - varones, top: arriba, width: varones, height: paso * 0.8, borderRadius: '16px 0 0 16px', background: color('a1')}} />
            <div style={{position: 'absolute', left: 640, top: arriba, width: mujeres, height: paso * 0.8, borderRadius: '0 16px 16px 0', background: color('amarillo')}} />
            <div style={{position: 'absolute', left: 440, top: arriba, width: 200, height: paso * 0.8, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 38, fontWeight: 700, textShadow: SOMBRA}}>{grupo.rotulo}</div>
          </div>
        );
      })}
      {nota && (
        <Entra desde={26} origen="cerca" x={90} y={y + alto + 80} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>{nota}</Entra>
      )}
    </>
  );
};

/** Una banda por categoría, apiladas en una sola columna que suma el total. */
export const Apilada = ({items, nota, y = 460, alto = 760}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const total = items.reduce((suma, item) => suma + item.valor, 0);
  const avance = tramo(cuadro, 6, 56);
  let acumulado = 0;
  return (
    <>
      {items.map((item) => {
        const parte = item.valor / total;
        const desde = acumulado;
        acumulado += parte;
        const visible = Math.min(Math.max(avance - desde, 0), parte);
        const arriba = y + desde * alto;
        const cuerpo = Math.min(48, Math.max(parte * alto * 0.5, 34));
        return (
          <div key={item.rotulo} style={{fontFamily: FUENTE, color: colores.blanco}}>
            <div style={{position: 'absolute', left: 110, top: arriba, width: 250, height: Math.max(visible * alto - 6, 0), borderRadius: 12, background: color(item.color)}} />
            <div style={{position: 'absolute', left: 400, top: arriba, height: parte * alto - 6, width: 600, display: 'flex', alignItems: 'center', gap: 24, opacity: tramo(visible / parte, 0.5, 1), textShadow: SOMBRA}}>
              <b style={{fontSize: cuerpo * 1.35, fontWeight: 800, width: 200, whiteSpace: 'nowrap'}}>{item.texto}</b>
              <span style={{fontSize: cuerpo, fontWeight: 600, lineHeight: 1.1}}>{item.rotulo}</span>
            </div>
          </div>
        );
      })}
      {nota && (
        <Entra desde={26} origen="cerca" x={90} y={y + alto + 24} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>{nota}</Entra>
      )}
    </>
  );
};

/** Cuatro meses del año, con la lluvia como nivel de agua y la temperatura media encima. */
export const Estaciones = ({items, nota, y = 500, alto = 520}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const maximo = Math.max(...items.map((item) => item.lluvia));
  const paso = 940 / items.length;
  return (
    <>
      {items.map((item, posicion) => {
        const inicio = 6 + posicion * 12;
        const avance = tramo(cuadro, inicio, inicio + 34);
        const nivel = (item.lluvia / maximo) * (alto - 150) * avance;
        const x = 70 + posicion * paso;
        const ancho = paso - 26;
        return (
          <React.Fragment key={item.mes}>
            <Entra desde={inicio} origen="abajo" x={x} y={y} ancho={ancho} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
              <div style={{position: 'relative', height: alto, borderRadius: 30, overflow: 'hidden', background: 'rgba(8,26,36,0.6)'}}>
                <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, height: nivel, background: color('a0'), opacity: 0.9}} />
                <div style={{position: 'absolute', top: 26, left: 0, right: 0, display: 'flex', justifyContent: 'center'}}>
                  <Icono nombre={item.icono} tamano={84} color={colores.amarillo} />
                </div>
                <div style={{position: 'absolute', bottom: 18, left: 0, right: 0, fontSize: 46, fontWeight: 800}}>{item.textoLluvia}</div>
              </div>
              <div style={{fontSize: 60, fontWeight: 800, color: colores.amarillo, lineHeight: 1.2, whiteSpace: 'nowrap'}}>{item.textoTemperatura}</div>
              <div style={{fontSize: 42, fontWeight: 700, lineHeight: 1.1}}>{item.mes}</div>
            </Entra>
          </React.Fragment>
        );
      })}
      {nota && (
        <Entra desde={40} origen="cerca" x={90} y={y + alto + 170} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>{nota}</Entra>
      )}
    </>
  );
};

const CUMBRES = [[0, 0.1], [0.12, 0.42], [0.2, 0.3], [0.33, 0.72], [0.42, 0.55], [0.56, 1], [0.68, 0.62], [0.8, 0.78], [1, 0.16]];

/** Un perfil de cerros o de llanura, según la altitud, con el nivel del lugar señalado. */
export const Altura = ({texto, rotulo, relieve, piso = 1180, nota}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const altos = {llanura: 90, ondulado: 230, serrano: 420, montanoso: 560};
  const alto = altos[relieve];
  if (alto === undefined) {
    throw new Error(`El relieve «${relieve}» no existe: ${Object.keys(altos).join(', ')}.`);
  }
  const subida = tramo(cuadro, 0, 44);
  const nivel = piso - alto * 0.72 * subida;
  const perfil = (escala, corrimiento) =>
    CUMBRES.map(([avance, altura]) => `${-80 + avance * 1240 + corrimiento} ${piso - alto * altura * escala * subida}`).join('L');
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <path d={`M${perfil(1.12, 70)}L1200 ${piso}L-80 ${piso}Z`} fill={color('a1')} opacity={0.45} />
        <path d={`M${perfil(0.86, -40)}L1200 ${piso}L-80 ${piso}Z`} fill={color('a0')} opacity={0.95} />
        <rect x={0} y={piso - 3} width={1080} height={16} fill={colores.principal} />
        <line x1={0} x2={1080 * subida} y1={nivel} y2={nivel} stroke={colores.amarillo} strokeWidth={6} strokeDasharray="22 14" />
        <circle cx={250} cy={nivel} r={22 * subida} fill={colores.amarillo} stroke="#ffffff" strokeWidth={6} />
      </svg>
      <Entra desde={18} origen="cerca" x={90} y={Math.min(Math.max(nivel - 330, 455), 760)} ancho={900} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <div style={{fontSize: 150, fontWeight: 800, color: colores.amarillo, lineHeight: 1.05}}>{texto}</div>
        <div style={{fontSize: 48, fontWeight: 700}}>{rotulo}</div>
      </Entra>
      {nota && (
        <Entra desde={30} origen="cerca" x={90} y={piso + 50} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance'}}>{nota}</Entra>
      )}
    </>
  );
};

/** Tarjetas en grilla con ícono, cantidad y rótulo: para contar establecimientos de distinto tipo. */
export const Grilla = ({items, nota, y = 450}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const alto = 330;
  return (
    <>
      {items.map((item, posicion) => {
        const columna = posicion % 2;
        const fila = Math.floor(posicion / 2);
        const inicio = 4 + posicion * 10;
        let origen = 'izquierda';
        if (columna === 1) {
          origen = 'derecha';
        }
        return (
          <Entra key={item.rotulo} desde={inicio} origen={origen} x={70 + columna * 480} y={y + fila * (alto + 30)} ancho={460} flota={4} estilo={{height: alto, boxSizing: 'border-box', background: PANEL_OSCURO, borderRadius: 34, padding: '26px 24px', display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center'}}>
            <IconoEnCirculo nombre={item.icono} diametro={104} fondo={color(item.color)} />
            <div style={{fontSize: 92, fontWeight: 800, lineHeight: 1.1}}>
              <NumeroQueCrece valor={item.valor} desde={inicio + 4} duracion={24} />
            </div>
            <div style={{fontSize: 42, fontWeight: 600, lineHeight: 1.1}}>{item.rotulo}</div>
          </Entra>
        );
      })}
      {nota && (
        <Entra desde={34} origen="cerca" x={90} y={y + Math.ceil(items.length / 2) * (alto + 30) + 6} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, textShadow: SOMBRA, textWrap: 'balance', opacity: tramo(cuadro, 30, 40)}}>{nota}</Entra>
      )}
    </>
  );
};

/** Dos momentos, frente a frente, con una flecha entre ambos. */
export const AntesYDespues = ({antes, despues, rotulo, base, icono, y = 520}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const lados = [{...antes, x: 60, tono: color('a0'), desde: 4}, {...despues, x: 600, tono: colores.amarillo, desde: 30}];
  return (
    <>
      <Entra desde={0} origen="centro" x={450} y={y - 80} flota={6}>
        <IconoEnCirculo nombre={icono} diametro={180} fondo={color('a1')} />
      </Entra>
      {lados.map((lado) => (
        <Entra key={lado.anio} desde={lado.desde} origen="abajo" x={lado.x} y={y + 160} ancho={420} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
          <div style={{fontFamily: FUENTE_DE_ETIQUETA, fontSize: 58}}>{lado.anio}</div>
          <div style={{fontSize: lado.cuerpo || 118, fontWeight: 800, color: lado.tono, lineHeight: 1.1, whiteSpace: 'nowrap'}}>{lado.texto}</div>
          {lado.base && <div style={{fontSize: 38, lineHeight: 1.2}}>{lado.base}</div>}
        </Entra>
      ))}
      <svg width={1080} height={1920} style={{position: 'absolute', opacity: tramo(cuadro, 20, 30)}}>
        <path d={`M490 ${y + 292} L${490 + 90 * tramo(cuadro, 20, 34)} ${y + 292}`} stroke="#ffffff" strokeWidth={14} strokeLinecap="round" />
        <path d={`M556 ${y + 262} L590 ${y + 292} L556 ${y + 322}`} stroke="#ffffff" strokeWidth={14} strokeLinecap="round" strokeLinejoin="round" fill="none" opacity={tramo(cuadro, 30, 38)} />
      </svg>
      <Entra desde={36} origen="cerca" x={90} y={y + 480} ancho={900} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <div style={{fontSize: 54, fontWeight: 700, lineHeight: 1.18}}>{rotulo}</div>
        {base && <div style={{fontSize: 40, marginTop: 12, lineHeight: 1.25}}>{base}</div>}
      </Entra>
    </>
  );
};

/** Cuadrícula de cien casillas, con las que corresponden pintadas en el orden en que se cuentan. */
export const Cien = ({valor, texto, rotulo, base, color = 'a0', y = 430}) => {
  const cuadro = useCurrentFrame();
  const tono = useColor()(color);
  const lado = 50;
  const paso = 57;
  const x = 540 - (10 * paso) / 2;
  const avance = tramo(cuadro, 8, 58) * valor;
  const casillas = [];
  for (let indice = 0; indice < 100; indice += 1) {
    const fila = 9 - Math.floor(indice / 10);
    let relleno = 'rgba(255,255,255,0.17)';
    if (indice < Math.round(avance)) {
      relleno = tono;
    }
    casillas.push(<rect key={indice} x={x + (indice % 10) * paso} y={y + fila * paso} width={lado} height={lado} rx={12} fill={relleno} />);
  }
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>{casillas}</svg>
      <Entra desde={22} origen="cerca" x={60} y={y + 10 * paso + 6} ancho={960} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <div style={{fontSize: 116, fontWeight: 800, color: colores.amarillo, lineHeight: 1.05}}>{texto}</div>
        <div style={{fontSize: 50, fontWeight: 700, lineHeight: 1.15}}>{rotulo}</div>
        {base && <div style={{fontSize: 40, marginTop: 6, lineHeight: 1.22}}>{base}</div>}
      </Entra>
    </>
  );
};

export const escribirValor = escribir;

const ALTO_DE_FILA_DE_LEYENDA = 74;

/** El anillo de los reels, con la nota debajo de la leyenda aunque esta ocupe varias filas. */
export const AnilloConLeyenda = ({nota, y = 700, radio = 230, ...anillo}) => (
  <>
    <Anillo {...anillo} y={y} radio={radio} />
    {nota && (
      <Entra desde={34} origen="cerca" x={90} y={y + radio + 96 + anillo.items.length * ALTO_DE_FILA_DE_LEYENDA} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 38, lineHeight: 1.25, opacity: 0.92, textShadow: SOMBRA}}>
        {nota}
      </Entra>
    )}
  </>
);
