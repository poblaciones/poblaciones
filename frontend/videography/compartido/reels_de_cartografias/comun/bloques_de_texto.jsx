/** Bloques con texto, íconos y cifras. Cada uno recibe su configuración desde guion.json. */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import {CUERPOS, Forma, colores, fuente, tramo} from '../../recursos/comunes/identidad';
import {
  Entra,
  FUENTE_DE_ETIQUETA,
  Icono,
  IconoEnCirculo,
  PANEL_OSCURO,
  TINTA,
  colorEnOrden,
  escribir,
  useColor,
  useMomento,
  useMomentos, useMomentosEnOrden,
} from './nucleo';

export const NumeroQueCrece = ({valor, decimales = 0, desde, duracion = 26, prefijo = '', sufijo = ''}) => {
  const cuadro = useCurrentFrame();
  const avance = tramo(cuadro, desde, desde + duracion);
  return `${prefijo}${escribir(valor * avance, decimales)}${sufijo}`;
};

/** Panel oscuro que acompaña al mapa: ícono, cifra, rótulo y, si las hay, barras o renglones. */
export const Ficha = ({icono, valor, decimales, sufijo, rotulo, base, barras = [], renglones = [], color = 'a0', x = 560, y = 470, ancho = 460, desde: cuando}) => {
  const tono = useColor()(color);
  const desde = useMomento(cuando, 8);
  const cuadro = useCurrentFrame();
  const maximo = Math.max(1, ...barras.map((barra) => barra.valor));
  return (
    <Entra desde={desde} origen="derecha" x={x} y={y} ancho={ancho} flota={4} estilo={{background: PANEL_OSCURO, borderRadius: 30, padding: '28px 32px', boxSizing: 'border-box', boxShadow: '0 20px 50px rgba(0,0,0,0.35)'}}>
      {icono && <IconoEnCirculo nombre={icono} diametro={104} fondo={tono} />}
      {valor !== undefined && (
        <div style={{fontSize: 100, fontWeight: 800, lineHeight: 1.1, marginTop: 12, whiteSpace: 'nowrap'}}>
          <NumeroQueCrece valor={valor} decimales={decimales} desde={desde + 4} sufijo={sufijo} />
        </div>
      )}
      <div style={{fontSize: 46, fontWeight: 600, lineHeight: 1.18}}>{rotulo}</div>
      {barras.map((barra, posicion) => (
        <div key={barra.rotulo} style={{marginTop: 18, opacity: tramo(cuadro, desde + 14 + posicion * 8, desde + 24 + posicion * 8)}}>
          <div style={{display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', gap: 12, fontSize: 42, lineHeight: 1.15}}>
            <span>{barra.rotulo}</span>
            <b>{barra.texto}</b>
          </div>
          <div style={{height: 12, borderRadius: 6, marginTop: 6, background: 'rgba(255,255,255,0.16)'}}>
            <div style={{height: 12, borderRadius: 6, background: tono, width: `${(barra.valor / maximo) * 100 * tramo(cuadro, desde + 16 + posicion * 8, desde + 40 + posicion * 8)}%`}} />
          </div>
        </div>
      ))}
      {renglones.map((renglon, posicion) => (
        <div key={renglon} style={{fontSize: 44, lineHeight: 1.2, marginTop: 16, color: tono, fontWeight: 700, opacity: tramo(cuadro, desde + 16 + posicion * 10, desde + 28 + posicion * 10)}}>
          {renglon}
        </div>
      ))}
      {base && <div style={{fontSize: CUERPOS.secundario, lineHeight: 1.25, marginTop: 16, opacity: 0.88}}>{base}</div>}
    </Entra>
  );
};

/** Tarjetas blancas inclinadas que llegan alternadas desde los costados. */
export const Carteles = ({items, y = 450, alto = 150, separacion = 172, x = 90, ancho = 900}) => {
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  return items.map((item, posicion) => {
    let origen = 'izquierda';
    let giro = -1.8;
    let corrimiento = -14;
    if (posicion % 2 === 1) {
      origen = 'derecha';
      giro = 1.6;
      corrimiento = 18;
    }
    return (
      <Entra
        key={item.texto}
        desde={momentos[posicion]}
        origen={origen}
        x={x + corrimiento}
        y={y + posicion * separacion}
        ancho={ancho}
        giro={giro}
        flota={4}
        estilo={{
          minHeight: alto,
          boxSizing: 'border-box',
          background: '#ffffff',
          color: TINTA,
          borderRadius: 26,
          padding: '18px 34px',
          display: 'flex',
          alignItems: 'center',
          gap: 28,
          boxShadow: '0 18px 40px rgba(0,0,0,0.3)',
        }}
      >
        {item.icono && <IconoEnCirculo nombre={item.icono} diametro={100} fondo={color(colorEnOrden(item, posicion))} />}
        {item.valor && <span style={{fontSize: 70, fontWeight: 800, whiteSpace: 'nowrap', color: colores.oscuro}}>{item.valor}</span>}
        <span style={{fontSize: 48, lineHeight: 1.15, fontWeight: 600}}>{item.texto}</span>
      </Entra>
    );
  });
};

const LUGARES_DE_PASTILLAS = [
  [90, 480, -3], [560, 600, 3], [130, 740, 2], [520, 880, -3], [80, 1020, 3], [540, 1140, -2], [240, 1270, 2],
];

/** Pastillas sueltas, para enumerar nombres; `lugares` reemplaza la disposición predeterminada. */
export const Pastillas = ({items, cuerpo = 54, lugares = LUGARES_DE_PASTILLAS}) => {
  const momentos = useMomentos(items);
  const color = useColor();
  return items.map((item, posicion) => {
    const [x, y, giro] = lugares[posicion];
    let fondo = colores.blanco;
    if (item.color !== undefined) {
      fondo = color(item.color);
    } else if (posicion % 3 === 1) {
      fondo = colores.amarillo;
    } else if (posicion % 3 === 2) {
      fondo = color('a0');
    }
    return (
      <Entra key={item.texto} desde={momentos[posicion]} origen="centro" x={x} y={y} giro={giro} flota={9} estilo={{whiteSpace: 'nowrap', width: 'max-content'}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 20, background: fondo, color: TINTA, borderRadius: 90, padding: `${cuerpo * 0.36}px ${cuerpo * 0.75}px`, fontSize: cuerpo, fontWeight: 700, boxShadow: '0 16px 36px rgba(0,0,0,0.3)'}}>
          {item.icono && <Icono nombre={item.icono} tamano={cuerpo * 1.15} color={TINTA} />}
          {item.texto}
        </div>
      </Entra>
    );
  });
};

/** Cifra grande con su rótulo sobre una pincelada y la base de cálculo debajo. */
export const CifraGrande = ({icono, valor, decimales, prefijo, sufijo, rotulo, base, y = 520, cuerpo = 230, color = 'amarillo', cuando}) => {
  const tono = useColor()(color);
  const desde = useMomento(cuando, 6);
  const cuadro = useCurrentFrame();
  let arribaDelNumero = y;
  if (icono) {
    arribaDelNumero = y + 210;
  }
  return (
    <>
      {icono && (
        <Entra desde={2} origen="centro" x={450} y={y} flota={8}>
          <IconoEnCirculo nombre={icono} diametro={180} fondo={tono} />
        </Entra>
      )}
      <Entra desde={desde} origen="abajo" x={0} y={arribaDelNumero} ancho={1080} flota={0} estilo={{textAlign: 'center', fontSize: cuerpo, fontWeight: 800, lineHeight: 1.05, color: tono, textShadow: '0 10px 34px rgba(0,0,0,0.4)', whiteSpace: 'nowrap'}}>
        <NumeroQueCrece valor={valor} decimales={decimales} desde={desde} duracion={34} prefijo={prefijo} sufijo={sufijo} />
      </Entra>
      <Entra desde={desde + 12} origen="abajo" x={90} y={arribaDelNumero + cuerpo * 1.12} ancho={900} flota={0} estilo={{textAlign: 'center'}}>
        <Forma nombre="franja_titulo" color={colores.oscuro} estilo={{left: 0, top: 0, width: 900 * tramo(cuadro, desde + 12, desde + 26), height: 122}} />
        <div style={{position: 'relative', fontSize: 58, fontWeight: 700, lineHeight: '112px', whiteSpace: 'nowrap'}}>{rotulo}</div>
      </Entra>
      {base && (
        <Entra desde={desde + 24} origen="cerca" x={110} y={arribaDelNumero + cuerpo * 1.12 + 146} ancho={860} flota={0} estilo={{textAlign: 'center', fontSize: 46, lineHeight: 1.25, textShadow: '0 3px 14px rgba(0,0,0,0.6)'}}>
          {base}
        </Entra>
      )}
    </>
  );
};

/** Frase sobre pinceladas, como en las placas: el último renglón va resaltado. */
export const Frase = ({renglones, y = 560, cuerpo = 74, estilo = 'blanca'}) => {
  const cuadro = useCurrentFrame();
  return renglones.map((renglon, posicion) => {
    const desde = 6 + posicion * 9;
    const resaltado = posicion === renglones.length - 1;
    let franja = colores.blanco_roto;
    let letra = colores.oscuro;
    if (resaltado) {
      franja = colores.principal;
      letra = colores.blanco;
    } else if (estilo === 'oscura') {
      franja = colores.oscuro;
      letra = colores.blanco;
    }
    return (
      <Entra key={renglon} desde={desde} origen="abajo" x={60} y={y + posicion * cuerpo * 1.62} ancho={960} flota={0} estilo={{textAlign: 'center'}}>
        <Forma nombre="franja_titulo" color={franja} estilo={{left: 0, top: 0, width: 960 * tramo(cuadro, desde, desde + 14), height: cuerpo * 1.52}} />
        <div style={{position: 'relative', fontSize: cuerpo, fontWeight: 800, color: letra, lineHeight: `${cuerpo * 1.42}px`, whiteSpace: 'nowrap'}}>{renglon}</div>
      </Entra>
    );
  });
};

/** Etiqueta amarilla rectangular, como el «NUEVO» y el año del reel de equipamientos. */
export const Etiqueta = ({texto, x, y, giro = 3, cuerpo = 60, cuando, color = 'amarillo'}) => {
  const desde = useMomento(cuando, 16);
  const tono = useColor()(color);
  return (
    <Entra desde={desde} origen="centro" x={x} y={y} giro={giro} estilo={{width: 'max-content', background: tono, color: TINTA, fontFamily: FUENTE_DE_ETIQUETA, fontSize: cuerpo, lineHeight: 1.1, padding: '14px 26px', whiteSpace: 'nowrap', boxShadow: '0 14px 32px rgba(0,0,0,0.3)'}}>
      {texto}
    </Entra>
  );
};

/** Globos de conversación, para preguntas y respuestas. */
export const Globos = ({items, y = 470, separacion = 250}) => {
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  return items.map((item, posicion) => {
    let origen = 'izquierda';
    let x = 70;
    let punta = {left: 60};
    let fondo = colores.blanco;
    if (posicion % 2 === 1) {
      origen = 'derecha';
      x = 250;
      punta = {right: 60};
      fondo = color('a0');
    }
    return (
      <Entra key={item.texto} desde={momentos[posicion]} origen={origen} x={x} y={y + posicion * separacion} ancho={760} flota={7}>
        <div style={{position: 'relative', background: fondo, color: TINTA, borderRadius: 44, padding: '34px 44px', fontSize: 56, fontWeight: 700, lineHeight: 1.18, boxShadow: '0 18px 40px rgba(0,0,0,0.3)'}}>
          {item.texto}
          <div style={{position: 'absolute', bottom: -30, width: 0, height: 0, borderLeft: '26px solid transparent', borderRight: '26px solid transparent', borderTop: `34px solid ${fondo}`, ...punta}} />
        </div>
      </Entra>
    );
  });
};

/** Ícono protagonista con otros que giran a su alrededor. */
export const Emblema = ({icono, alrededor = [], x = 540, y = 850, radio = 340, diametro = 300, color = 'amarillo'}) => {
  const cuadro = useCurrentFrame();
  const tono = useColor();
  const momentos = useMomentos([{texto: 'centro'}, ...alrededor]);
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <circle cx={x} cy={y} r={radio} fill="none" stroke="rgba(255,255,255,0.4)" strokeWidth={4} strokeDasharray="4 22" strokeLinecap="round" transform={`rotate(${cuadro * 0.25} ${x} ${y})`} />
      </svg>
      <Entra desde={2} origen="centro" x={x - diametro / 2} y={y - diametro / 2} flota={6}>
        <IconoEnCirculo nombre={icono} diametro={diametro} fondo={tono(color)} />
      </Entra>
      {alrededor.map((item, posicion) => {
        const angulo = ((posicion / alrededor.length) * 360 - 90 + cuadro * 0.12) * (Math.PI / 180);
        const izquierda = x + Math.cos(angulo) * radio;
        const arriba = y + Math.sin(angulo) * radio;
        return (
          <Entra key={item.icono} desde={momentos[posicion + 1]} origen="centro" x={izquierda - 150} y={arriba - 75} ancho={300} flota={0} estilo={{display: 'flex', flexDirection: 'column', alignItems: 'center'}}>
            <IconoEnCirculo nombre={item.icono} diametro={150} fondo={tono(colorEnOrden(item, posicion))} />
            {item.texto && <div style={{marginTop: 10, fontSize: 44, fontWeight: 700, lineHeight: 1.1, textAlign: 'center', textShadow: '0 3px 12px rgba(0,0,0,0.85)'}}>{item.texto}</div>}
          </Entra>
        );
      })}
    </>
  );
};

/** Planilla de preguntas que se va tildando. */
export const Formulario = ({titulo, items, x = 130, y = 440, ancho = 820, giro = -1.5}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  return (
    <Entra desde={0} origen="abajo" x={x} y={y} ancho={ancho} giro={giro} flota={4}>
      <div style={{background: '#fdfcf8', color: TINTA, borderRadius: 14, padding: '46px 50px 40px', boxShadow: '0 26px 60px rgba(0,0,0,0.38)'}}>
        <div style={{position: 'absolute', left: ancho / 2 - 130, top: -34, width: 260, height: 70, borderRadius: 18, background: '#9fb4bd', border: '6px solid #7d949e', boxSizing: 'border-box'}} />
        <div style={{fontFamily: FUENTE_DE_ETIQUETA, fontSize: 50, color: colores.oscuro, textAlign: 'center', marginBottom: 12}}>{titulo}</div>
        {items.map((item, posicion) => {
          const tilde = tramo(cuadro, momentos[posicion] + 6, momentos[posicion] + 16);
          return (
            <div key={item.texto} style={{display: 'flex', alignItems: 'center', gap: 28, padding: '20px 0', borderBottom: '3px dashed #c9d6db', fontSize: 50, fontWeight: 600, lineHeight: 1.15}}>
              <div style={{width: 68, height: 68, flexShrink: 0, border: `6px solid ${colores.oscuro}`, borderRadius: 12, display: 'flex', alignItems: 'center', justifyContent: 'center', background: '#ffffff'}}>
                <div style={{transform: `scale(${tilde * 1.25})`, opacity: tilde}}>
                  <Icono nombre="check" tamano={62} color={color('a0')} grosor={4} />
                </div>
              </div>
              <span style={{opacity: 0.35 + 0.65 * tramo(cuadro, momentos[posicion], momentos[posicion] + 10)}}>{item.texto}</span>
              {item.icono && <Icono nombre={item.icono} tamano={64} color={colores.oscuro} estilo={{marginLeft: 'auto'}} />}
            </div>
          );
        })}
      </div>
    </Entra>
  );
};

/** Texto corrido o nota breve, sin recuadro. */
export const Texto = ({texto, y, x = 90, ancho = 900, cuerpo = CUERPOS.dato, color = 'blanco', peso = 600, cuando}) => {
  const desde = useMomento(cuando, 18);
  const tono = useColor()(color);
  return (
    <Entra desde={desde} origen="cerca" x={x} y={y} ancho={ancho} flota={0} estilo={{textAlign: 'center', fontFamily: fuente, fontSize: cuerpo, fontWeight: peso, lineHeight: 1.25, color: tono, textWrap: 'balance', textShadow: '0 3px 14px rgba(0,0,0,0.65)'}}>
      {texto}
    </Entra>
  );
};
