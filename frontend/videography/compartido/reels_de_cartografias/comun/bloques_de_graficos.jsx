/** Gráficos: columnas, barras, líneas, repetición de figuras, superficies a escala, anillo y línea de tiempo. */
import React from 'react';
import {useCurrentFrame} from 'remotion';
import provincias from '../../recursos/geografia/provincias.json';
import {Provincia} from '../../recursos/comunes/Provincia';
import {proyectar} from '../../recursos/comunes/MapaPuntos';
import {CUERPOS, colores, tramo} from '../../recursos/comunes/identidad';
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
  useMomentos, useMomentosEnOrden,
  usePieza,
} from './nucleo';
import {NumeroQueCrece} from './bloques_de_texto';
import {vistaDe} from './mapa';

const SOMBRA = '0 3px 14px rgba(0,0,0,0.65)';

export const Columnas = ({items, decimales = 0, sufijo = '', piso = 1170, alto = 540, x = 90, ancho = 900, nota, cuerpo: cuerpoPedido}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  const maximo = Math.max(...items.map((item) => item.valor));
  const paso = ancho / items.length;
  const anchoDeColumna = Math.min(paso * 0.72, 250);
  let cuerpo = 66;
  if (items.length > 4) {
    cuerpo = 50;
  }
  if (cuerpoPedido !== undefined) {
    cuerpo = cuerpoPedido;
  }
  return (
    <>
      <div style={{position: 'absolute', left: x, top: piso, width: ancho * tramo(cuadro, 0, 14), height: 6, borderRadius: 3, background: 'rgba(255,255,255,0.65)'}} />
      {items.map((item, posicion) => {
        const avance = tramo(cuadro, momentos[posicion], momentos[posicion] + 22);
        const altura = (item.valor / maximo) * alto * avance;
        const centro = x + paso * (posicion + 0.5);
        const tono = color(colorEnOrden(item, posicion));
        return (
          <div key={item.rotulo} style={{opacity: Math.min(avance * 4, 1), color: colores.blanco, fontFamily: "'Open Sans Variable', sans-serif"}}>
            <div style={{position: 'absolute', left: centro - anchoDeColumna / 2, top: piso - altura, width: anchoDeColumna, height: altura, borderRadius: '20px 20px 0 0', background: `linear-gradient(180deg, ${tono}, ${tono}cc)`, overflow: 'hidden', display: 'flex', justifyContent: 'center', alignItems: 'flex-end'}}>
              {item.icono && <Icono nombre={item.icono} tamano={anchoDeColumna * 0.55} color="rgba(255,255,255,0.75)" estilo={{marginBottom: 22}} />}
            </div>
            <div style={{position: 'absolute', left: centro - paso / 2 - 30, width: paso + 60, top: piso - altura - cuerpo * 1.4, textAlign: 'center', fontSize: cuerpo, fontWeight: 800, whiteSpace: 'nowrap', textShadow: SOMBRA}}>
              <NumeroQueCrece valor={item.valor} decimales={decimales} desde={momentos[posicion]} duracion={22} sufijo={sufijo} />
            </div>
            <div style={{position: 'absolute', left: centro - paso / 2, width: paso, top: piso + 18, textAlign: 'center', fontSize: 44, fontWeight: 600, lineHeight: 1.12, textShadow: SOMBRA}}>{item.rotulo}</div>
          </div>
        );
      })}
      {nota && <Nota texto={nota} y={piso + 130} />}
    </>
  );
};

const Nota = ({texto, y}) => (
  <Entra desde={26} origen="cerca" x={90} y={y} ancho={900} flota={0} estilo={{textAlign: 'center', fontSize: 40, lineHeight: 1.25, opacity: 0.92, textShadow: SOMBRA, textWrap: 'balance'}}>
    {texto}
  </Entra>
);

export const Barras = ({items, decimales = 0, sufijo = '', maximo: tope, y = 460, separacion = 168, x = 90, ancho = 900, nota}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  let maximo = Math.max(...items.map((item) => item.valor));
  if (tope !== undefined) {
    maximo = tope;
  }
  return (
    <>
      {items.map((item, posicion) => {
        const avance = tramo(cuadro, momentos[posicion], momentos[posicion] + 24);
        let izquierda = x;
        if (item.icono) {
          izquierda = x + 140;
        }
        const largo = ancho - (izquierda - x);
        const tono = color(colorEnOrden(item, posicion));
        return (
          <div key={item.rotulo} style={{opacity: Math.min(avance * 4, 1), color: colores.blanco, fontFamily: "'Open Sans Variable', sans-serif"}}>
            {item.icono && (
              <div style={{position: 'absolute', left: x, top: y + posicion * separacion + 4}}>
                <IconoEnCirculo nombre={item.icono} diametro={112} fondo={tono} />
              </div>
            )}
            <div style={{position: 'absolute', left: izquierda, width: largo, top: y + posicion * separacion, display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', textShadow: SOMBRA}}>
              <span style={{fontSize: 48, fontWeight: 600}}>{item.rotulo}</span>
              <span style={{fontSize: 60, fontWeight: 800}}>
                <NumeroQueCrece valor={item.valor} decimales={decimales} desde={momentos[posicion]} duracion={24} sufijo={sufijo} />
              </span>
            </div>
            <div style={{position: 'absolute', left: izquierda, width: largo, top: y + posicion * separacion + 78, height: 36, borderRadius: 18, background: 'rgba(255,255,255,0.18)'}}>
              <div style={{width: `${Math.max((item.valor / maximo) * 100 * avance, 4)}%`, height: 36, borderRadius: 18, background: tono}} />
            </div>
          </div>
        );
      })}
      {nota && <Nota texto={nota} y={y + items.length * separacion + 16} />}
    </>
  );
};

/** Serie en el tiempo que se dibuja de izquierda a derecha, con el valor del primer y del último año. */
export const Linea = ({series, decimales = 0, sufijo = '', piso = 1170, alto = 540, x = 130, ancho = 820, desdeCero = true, nota}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const avance = tramo(cuadro, 8, 70);
  const todos = series.flatMap((serie) => serie.puntos);
  const anios = todos.map(([anio]) => anio);
  const valores = todos.map(([, valor]) => valor);
  const primero = Math.min(...anios);
  const ultimo = Math.max(...anios);
  let minimo = 0;
  if (!desdeCero) {
    minimo = Math.min(...valores) * 0.94;
  }
  const maximo = Math.max(...valores);
  const enPantalla = ([anio, valor]) => [
    x + ((anio - primero) / (ultimo - primero)) * ancho,
    piso - ((valor - minimo) / (maximo - minimo)) * alto,
  ];
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <clipPath id="avance-de-la-linea">
          <rect x={0} y={0} width={x + ancho * avance + 14} height={1920} />
        </clipPath>
        {[0.25, 0.5, 0.75, 1].map((altura) => (
          <line key={altura} x1={x - 40} x2={x + ancho + 40} y1={piso - alto * altura} y2={piso - alto * altura} stroke="rgba(255,255,255,0.16)" strokeWidth={3} strokeDasharray="6 14" />
        ))}
        <line x1={x - 40} x2={x + ancho + 40} y1={piso} y2={piso} stroke="rgba(255,255,255,0.7)" strokeWidth={5} />
        <g clipPath="url(#avance-de-la-linea)">
          {series.map((serie) => {
            const vertices = serie.puntos.map(enPantalla);
            const trazo = vertices.map((vertice) => vertice.join(' ')).join('L');
            const tono = color(serie.color);
            return (
              <g key={serie.nombre}>
                {series.length === 1 && <path d={`M${x} ${piso}L${trazo}L${x + ancho} ${piso}Z`} fill={tono} opacity={0.24} />}
                <path d={`M${trazo}`} fill="none" stroke={tono} strokeWidth={14} strokeLinejoin="round" strokeLinecap="round" />
                {vertices.map((vertice) => (
                  <circle key={vertice.join()} cx={vertice[0]} cy={vertice[1]} r={13} fill="#ffffff" stroke={tono} strokeWidth={7} />
                ))}
              </g>
            );
          })}
        </g>
      </svg>
      {series.map((serie) => {
        const inicial = serie.puntos[0];
        const final = serie.puntos[serie.puntos.length - 1];
        const [xInicial, yInicial] = enPantalla(inicial);
        const [xFinal, yFinal] = enPantalla(final);
        // El valor final va debajo de la línea cuando arriba lo taparía ella misma u otra serie.
        const tieneOtraEncima = series.some((otra) => {
          const [, yDeLaOtra] = enPantalla(otra.puntos[otra.puntos.length - 1]);
          return otra !== serie && yDeLaOtra < yFinal && yFinal - yDeLaOtra < 130;
        });
        let arribaDelValorFinal = yFinal - 112;
        const viene = serie.puntos[serie.puntos.length - 2];
        const bajaSola = series.length === 1 && viene[1] > final[1];
        if (tieneOtraEncima || bajaSola) {
          arribaDelValorFinal = yFinal + 26;
        }
        // El nombre de la serie va por encima del tramo central de su línea, no de la recta entre los extremos.
        const centro = (xInicial + xFinal) / 2;
        const alturasDelCentro = serie.puntos.map(enPantalla).filter(([xDelPunto]) => Math.abs(xDelPunto - centro) < 220).map(([, yDelPunto]) => yDelPunto);
        const arribaDelNombre = Math.min((yInicial + yFinal) / 2, ...alturasDelCentro) - 96;
        return (
          <React.Fragment key={serie.nombre}>
            <Entra desde={10} x={xInicial - 90} y={yInicial - 112} ancho={340} flota={0} estilo={{fontSize: 60, fontWeight: 800, textShadow: SOMBRA, whiteSpace: 'nowrap'}}>
              {escribir(inicial[1], decimales)}{sufijo}
            </Entra>
            <Entra desde={62} x={xFinal - 280} y={arribaDelValorFinal} ancho={360} flota={0} estilo={{fontSize: 66, fontWeight: 800, textAlign: 'right', color: colores.amarillo, textShadow: SOMBRA, whiteSpace: 'nowrap'}}>
              {escribir(final[1], decimales)}{sufijo}
            </Entra>
            {series.length > 1 && (
              <Entra desde={40} x={centro - 200} y={arribaDelNombre} ancho={400} flota={0} estilo={{fontSize: 46, fontWeight: 700, textAlign: 'center', color: color(serie.color), textShadow: SOMBRA}}>
                {serie.nombre}
              </Entra>
            )}
          </React.Fragment>
        );
      })}
      <div style={{position: 'absolute', left: x - 70, width: ancho + 140, top: piso + 18, display: 'flex', justifyContent: 'space-between', fontFamily: FUENTE_DE_ETIQUETA, fontSize: 48, color: colores.blanco, opacity: tramo(cuadro, 4, 18)}}>
        <span>{primero}</span>
        <span>{ultimo}</span>
      </div>
      {nota && <Nota texto={nota} y={piso + 100} />}
    </>
  );
};

const SILUETAS = {
  persona: <><circle cx={50} cy={24} r={21} /><path d="M12 100 L12 76 Q12 50 50 50 Q88 50 88 76 L88 100 Z" /></>,
  casa: <path d="M50 6 L98 48 L84 48 L84 96 L60 96 L60 66 L40 66 L40 96 L16 96 L16 48 L2 48 Z" />,
  arbol: <path d="M50 2 L80 38 L66 38 L90 70 L58 70 L58 98 L42 98 L42 70 L10 70 L34 38 L20 38 Z" />,
  edificio: <path d="M18 98 L18 10 L82 10 L82 98 L58 98 L58 78 L42 78 L42 98 Z M32 24h12v12h-12z M56 24h12v12h-12z M32 48h12v12h-12z M56 48h12v12h-12z" fillRule="evenodd" />,
  nino: <><circle cx={50} cy={34} r={19} /><path d="M20 100 L20 82 Q20 58 50 58 Q80 58 80 82 L80 100 Z" /></>,
  bolsa: <path d="M38 6 L62 6 L56 22 Q92 40 88 76 Q86 98 50 98 Q14 98 12 76 Q8 40 44 22 Z" />,
  escuela: <path d="M48 4 L48 0 L54 0 L74 8 L54 16 L54 22 L78 38 L96 38 L96 96 L62 96 L62 68 L40 68 L40 96 L4 96 L4 38 L24 38 L48 22 Z" />,
  plato: <><circle cx={50} cy={50} r={46} /><circle cx={50} cy={50} r={27} fill="rgba(8,40,52,0.35)" /></>,
};

/** Siluetas repetidas, de las que se pinta la parte que corresponde; admite fracciones. */
export const Repetidas = ({silueta, pintadas, total = 10, porFila = 5, y = 470, x = 110, ancho = 860, texto, rotulo, base, color = 'a0', cuando}) => {
  const cuadro = useCurrentFrame();
  const tono = useColor()(color);
  const [desde] = useMomentos([{cuando}]);
  const avance = tramo(cuadro, desde, desde + 40) * pintadas;
  const paso = ancho / porFila;
  const lado = paso * 0.8;
  const filas = Math.ceil(total / porFila);
  const debajo = y + filas * (paso * 0.98) + 10;
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        {Array.from({length: total}, (_, indice) => {
          const columna = indice % porFila;
          const fila = Math.floor(indice / porFila);
          const aparicion = tramo(cuadro, indice * 1.2, indice * 1.2 + 10);
          const llenado = Math.min(Math.max(avance - indice, 0), 1);
          return (
            <g key={indice} transform={`translate(${x + columna * paso + paso * 0.1} ${y + fila * paso * 0.98}) scale(${(lado / 100) * aparicion})`}>
              <clipPath id={`relleno-${silueta}-${indice}`}><rect x={0} y={0} width={100 * llenado} height={102} /></clipPath>
              <g fill="rgba(255,255,255,0.3)">{SILUETAS[silueta]}</g>
              <g fill={tono} clipPath={`url(#relleno-${silueta}-${indice})`}>{SILUETAS[silueta]}</g>
            </g>
          );
        })}
      </svg>
      <Entra desde={desde + 18} origen="cerca" x={60} y={debajo} ancho={960} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <span style={{fontSize: 132, fontWeight: 800, color: colores.amarillo, lineHeight: 1.05}}>{texto}</span>
        <div style={{fontSize: 52, fontWeight: 700, lineHeight: 1.18}}>{rotulo}</div>
        {base && <div style={{fontSize: 40, marginTop: 10, lineHeight: 1.22}}>{base}</div>}
      </Entra>
    </>
  );
};

/** Siluetas de provincias con su nombre y su valor. */
export const Siluetas = ({items, y = 470, alto = 480}) => {
  const momentos = useMomentos(items);
  const color = useColor();
  const paso = 980 / items.length;
  return items.map((item, posicion) => {
    let altoPropio = alto;
    if (item.escala !== undefined) {
      altoPropio = alto * item.escala;
    }
    return (
      <Entra key={item.nombre} desde={momentos[posicion]} origen="abajo" x={50 + posicion * paso} y={y} ancho={paso} flota={7} estilo={{textAlign: 'center'}}>
        <div style={{height: alto, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
          <Provincia codigo={item.codigo} ancho={paso - 50} alto={altoPropio} relleno={color(colorEnOrden(item, posicion))} />
        </div>
        <div style={{fontSize: 48, fontWeight: 700, lineHeight: 1.12, marginTop: 22, textShadow: SOMBRA}}>{item.nombre}</div>
        <div style={{fontSize: 80, fontWeight: 800, color: colores.amarillo, lineHeight: 1.15, textShadow: SOMBRA}}>{item.texto}</div>
        {item.base && <div style={{fontSize: 38, lineHeight: 1.2, textShadow: SOMBRA, padding: '0 14px'}}>{item.base}</div>}
      </Entra>
    );
  });
};

const centroDe = (codigo) => {
  const mayor = provincias[codigo].anillos.reduce((elegido, anillo) => {
    if (anillo.length > elegido.length) {
      return anillo;
    }
    return elegido;
  });
  const longitudes = mayor.map(([longitud]) => longitud);
  const latitudes = mayor.map(([, latitud]) => latitud);
  return [(Math.min(...longitudes) + Math.max(...longitudes)) / 2, (Math.min(...latitudes) + Math.max(...latitudes)) / 2];
};

/** Rótulos unidos por una línea a una provincia o a un punto del mapa. Requiere la misma vista que el mapa de la escena. */
export const Llamados = ({vista, items, cuerpo = 46}) => {
  const momentos = useMomentos(items);
  const cuadro = useCurrentFrame();
  const color = useColor();
  const camara = vistaDe(vista);
  return items.map((item, posicion) => {
    let lugar = item.lonlat;
    if (item.codigo !== undefined) {
      lugar = centroDe(item.codigo);
    }
    const [xDelPunto, yDelPunto] = proyectar(lugar, camara);
    const desde = Math.max(momentos[posicion], 14);
    const avance = tramo(cuadro, desde, desde + 12);
    const tono = color(colorEnOrden(item, posicion));
    let ancho = 400;
    if (item.ancho !== undefined) {
      ancho = item.ancho;
    }
    let xDeUnion = item.x;
    if (item.x + ancho / 2 < xDelPunto) {
      xDeUnion = item.x + ancho;
    }
    return (
      <React.Fragment key={item.nombre}>
        <svg width={1080} height={1920} style={{position: 'absolute'}}>
          <line x1={xDelPunto} y1={yDelPunto} x2={xDelPunto + (xDeUnion - xDelPunto) * avance} y2={yDelPunto + (item.y + 50 - yDelPunto) * avance} stroke="#ffffff" strokeWidth={5} />
          <circle cx={xDelPunto} cy={yDelPunto} r={13 * avance} fill={tono} stroke="#ffffff" strokeWidth={5} />
        </svg>
        <Entra desde={desde + 6} origen="centro" x={item.x} y={item.y} ancho={ancho} flota={3} estilo={{background: PANEL_OSCURO, border: `4px solid ${tono}`, borderRadius: 22, padding: '12px 22px', boxSizing: 'border-box'}}>
          <div style={{fontSize: cuerpo, fontWeight: 700, lineHeight: 1.12}}>{item.nombre}</div>
          {item.texto && <div style={{fontSize: cuerpo * 1.35, fontWeight: 800, color: tono, lineHeight: 1.12}}>{item.texto}</div>}
          {item.base && <div style={{fontSize: CUERPOS.secundario, lineHeight: 1.18}}>{item.base}</div>}
        </Entra>
      </React.Fragment>
    );
  });
};

/** Escala de color del mapa: valores extremos de la serie. */
export const Escala = ({minimo, maximo, color = 'a0', x = 90, y = 1290, ancho = 420}) => {
  const tono = useColor()(color);
  return (
    <Entra desde={16} origen="cerca" x={x} y={y} ancho={ancho} flota={0} estilo={{fontSize: 42, fontWeight: 700, textShadow: SOMBRA}}>
      <div style={{height: 26, borderRadius: 13, background: `linear-gradient(90deg, rgba(255,255,255,0.2), ${tono})`}} />
      <div style={{display: 'flex', justifyContent: 'space-between', marginTop: 4}}>
        <span>{minimo}</span>
        <span>{maximo}</span>
      </div>
    </Entra>
  );
};

const SEPARACION_DE_SUPERFICIES = 40;
const ANCHO_MINIMO_DE_ROTULO = 230;

/** Superficies proporcionales al valor, para comparar tamaños. */
export const Superficies = ({items, y = 480, alto = 560, nota}) => {
  const momentos = useMomentos(items);
  const cuadro = useCurrentFrame();
  const color = useColor();
  const lados = items.map((item) => Math.sqrt(item.valor));
  const espacios = (items.length - 1) * SEPARACION_DE_SUPERFICIES;
  // Una superficie chica ocupa igual el ancho que necesita su rótulo.
  const anchosCon = (escala) => lados.map((lado) => Math.max(lado * escala, ANCHO_MINIMO_DE_ROTULO));
  const anchoTotalCon = (escala) => anchosCon(escala).reduce((suma, ancho) => suma + ancho, espacios);
  let escala = alto / Math.max(...lados);
  while (anchoTotalCon(escala) > 960) {
    escala *= 0.98;
  }
  const anchos = anchosCon(escala);
  let izquierda = 540 - anchoTotalCon(escala) / 2;
  return (
    <>
      {items.map((item, posicion) => {
        const lado = lados[posicion] * escala;
        const x = izquierda + (anchos[posicion] - lado) / 2;
        izquierda += anchos[posicion] + SEPARACION_DE_SUPERFICIES;
        const avance = tramo(cuadro, momentos[posicion], momentos[posicion] + 20);
        const tono = color(colorEnOrden(item, posicion));
        return (
          <React.Fragment key={item.rotulo}>
            <div style={{position: 'absolute', left: x + (lado * (1 - avance)) / 2, top: y + alto - lado * avance, width: lado * avance, height: lado * avance, background: tono, borderRadius: 18, boxShadow: '0 18px 44px rgba(0,0,0,0.35)', display: 'flex', alignItems: 'center', justifyContent: 'center', overflow: 'hidden'}}>
              {item.icono && <Icono nombre={item.icono} tamano={lado * 0.45} color="rgba(255,255,255,0.8)" />}
            </div>
            <Entra desde={momentos[posicion] + 8} origen="cerca" x={x + lado / 2 - 230} y={y + alto + 20} ancho={460} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
              <div style={{fontSize: 62, fontWeight: 800, color: colores.amarillo, lineHeight: 1.1}}>{item.texto}</div>
              <div style={{fontSize: 44, fontWeight: 600, lineHeight: 1.15}}>{item.rotulo}</div>
            </Entra>
          </React.Fragment>
        );
      })}
      {nota && <Nota texto={nota} y={y + alto + 180} />}
    </>
  );
};

/** Contornos reales dibujados a una misma escala. */
export const Contornos = ({items, y = 470, alto = 520, nota}) => {
  const {graficos} = usePieza();
  const momentos = useMomentos(items);
  const color = useColor();
  const medidas = items.map((item) => {
    const anillos = graficos.poligonos[item.poligono];
    const todos = anillos.flat();
    const latitudes = todos.map(([, latitud]) => latitud);
    const longitudes = todos.map(([longitud]) => longitud);
    const compresion = Math.cos((((Math.min(...latitudes) + Math.max(...latitudes)) / 2) * Math.PI) / 180);
    return {
      anillos,
      compresion,
      oeste: Math.min(...longitudes),
      norte: Math.max(...latitudes),
      ancho: (Math.max(...longitudes) - Math.min(...longitudes)) * compresion,
      alto: Math.max(...latitudes) - Math.min(...latitudes),
    };
  });
  const anchoTotal = medidas.reduce((suma, medida) => suma + medida.ancho, 0);
  const escala = Math.min((940 - (items.length - 1) * 50) / anchoTotal, alto / Math.max(...medidas.map((medida) => medida.alto)));
  let izquierda = 540 - (anchoTotal * escala + (items.length - 1) * 50) / 2;
  return (
    <>
      {items.map((item, posicion) => {
        const medida = medidas[posicion];
        const x = izquierda;
        const ancho = medida.ancho * escala;
        izquierda += ancho + 50;
        const tono = color(colorEnOrden(item, posicion));
        const trazo = medida.anillos
          .map((anillo) => `M${anillo.map(([longitud, latitud]) => `${((longitud - medida.oeste) * medida.compresion * escala).toFixed(1)} ${((medida.norte - latitud) * escala).toFixed(1)}`).join('L')}Z`)
          .join('');
        return (
          <React.Fragment key={item.nombre}>
            <Entra desde={momentos[posicion]} origen="centro" x={x} y={y + (alto - medida.alto * escala) / 2} flota={6}>
              <svg width={ancho} height={medida.alto * escala} style={{overflow: 'visible', filter: 'drop-shadow(0 18px 26px rgba(0,0,0,0.4))'}}>
                <path d={trazo} fill={tono} stroke="#ffffff" strokeWidth={4} strokeLinejoin="round" />
              </svg>
            </Entra>
            <Entra desde={momentos[posicion] + 8} origen="cerca" x={x + ancho / 2 - 240} y={y + alto + 24} ancho={480} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
              <div style={{fontSize: 48, fontWeight: 700, lineHeight: 1.12}}>{item.nombre}</div>
              <div style={{fontSize: 62, fontWeight: 800, color: colores.amarillo, lineHeight: 1.15}}>{item.texto}</div>
            </Entra>
          </React.Fragment>
        );
      })}
      {nota && <Nota texto={nota} y={y + alto + 170} />}
    </>
  );
};

/** Anillo de partes de un total, con la cifra principal en el centro. */
export const Anillo = ({items, centro, rotulo, x = 540, y = 780, radio = 260, grosor = 92, nota}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const avance = tramo(cuadro, 4, 44);
  const total = items.reduce((suma, item) => suma + item.valor, 0);
  const perimetro = 2 * Math.PI * radio;
  let acumulado = 0;
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <circle cx={x} cy={y} r={radio} fill="none" stroke="rgba(255,255,255,0.14)" strokeWidth={grosor} />
        {items.map((item, posicion) => {
          const parte = item.valor / total;
          const inicio = acumulado;
          acumulado += parte;
          const visible = Math.min(Math.max(avance - inicio, 0), parte);
          return (
            <circle key={item.rotulo} cx={x} cy={y} r={radio} fill="none" stroke={color(colorEnOrden(item, posicion))} strokeWidth={grosor} strokeDasharray={`${visible * perimetro} ${perimetro}`} strokeDashoffset={-inicio * perimetro} transform={`rotate(-90 ${x} ${y})`} />
          );
        })}
      </svg>
      <Entra desde={16} origen="centro" x={x - 220} y={y - 95} ancho={440} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <div style={{fontSize: 104, fontWeight: 800, lineHeight: 1.05, color: colores.amarillo}}>{centro}</div>
        <div style={{fontSize: 44, fontWeight: 600, lineHeight: 1.12}}>{rotulo}</div>
      </Entra>
      <Entra desde={24} origen="cerca" x={70} y={y + radio + 84} ancho={940} flota={0} estilo={{display: 'flex', flexWrap: 'wrap', justifyContent: 'center', gap: '12px 40px', fontSize: 46, fontWeight: 600, textShadow: SOMBRA}}>
        {items.map((item, posicion) => (
          <span key={item.rotulo} style={{display: 'flex', alignItems: 'center', gap: 14}}>
            <span style={{width: 36, height: 36, borderRadius: 10, background: color(colorEnOrden(item, posicion))}} />
            {item.rotulo} <b>{item.texto}</b>
          </span>
        ))}
      </Entra>
      {nota && <Nota texto={nota} y={y + radio + 240} />}
    </>
  );
};

/** Hitos en el tiempo sobre una línea vertical que avanza. */
export const Tiempo = ({items, y = 470, separacion = 205}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentosEnOrden(items);
  const color = useColor();
  const ultimo = momentos[momentos.length - 1];
  return (
    <>
      <div style={{position: 'absolute', left: 344, top: y + 50, width: 10, borderRadius: 5, background: 'rgba(255,255,255,0.55)', height: (items.length - 1) * separacion * tramo(cuadro, 2, ultimo + 6)}} />
      {items.map((item, posicion) => {
        const tono = color(colorEnOrden(item, posicion));
        return (
          <React.Fragment key={item.hito + item.texto}>
            <Entra desde={momentos[posicion]} origen="centro" x={299} y={y + posicion * separacion} flota={0}>
              <div style={{width: 100, height: 100, borderRadius: '50%', background: tono, border: '8px solid #ffffff', boxSizing: 'border-box', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
                {item.icono && <Icono nombre={item.icono} tamano={52} color={TINTA} />}
              </div>
            </Entra>
            <Entra desde={momentos[posicion] + 3} origen="izquierda" x={50} y={y + posicion * separacion + 14} ancho={230} flota={0} estilo={{textAlign: 'right', fontFamily: FUENTE_DE_ETIQUETA, fontSize: 64, color: colores.amarillo, textShadow: SOMBRA}}>
              {item.hito}
            </Entra>
            <Entra desde={momentos[posicion] + 5} origen="derecha" x={430} y={y + posicion * separacion} ancho={580} flota={0} estilo={{height: 100, display: 'flex', alignItems: 'center', fontSize: 50, fontWeight: 700, lineHeight: 1.15, textShadow: SOMBRA}}>
              {item.texto}
            </Entra>
          </React.Fragment>
        );
      })}
    </>
  );
};
