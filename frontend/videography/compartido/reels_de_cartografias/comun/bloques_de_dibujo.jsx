/** Dibujos: papel rasgado con cinta o clip, foto enmarcada, capas apiladas, calle, relieve, bosque y cinta de nombres. */
import React from 'react';
import {Img, staticFile, useCurrentFrame} from 'remotion';
import provincias from '../../recursos/geografia/provincias.json';
import {MapaPuntos, proyectar} from '../../recursos/comunes/MapaPuntos';
import {Forma, colores, fuente, tramo} from '../../recursos/comunes/identidad';
import {
  Entra,
  FUENTE_DE_ETIQUETA,
  Icono,
  IconoEnCirculo,
  TINTA,
  colorEnOrden,
  useColor,
  useEntrada,
  useMomentos,
  usePieza,
} from './nucleo';

const SOMBRA = '0 3px 14px rgba(0,0,0,0.65)';

const azar = (indice, semilla) => {
  const valor = Math.sin(indice * 127.1 + semilla * 311.7) * 43758.5453;
  return valor - Math.floor(valor);
};

const PASO_DEL_RASGADO = 11;

/** Contorno de papel rasgado: ondas largas con dientes cortos en los cuatro lados. */
const contornoRasgado = (ancho, alto, semilla) => {
  const desvio = (posicion, lado) => {
    const onda = Math.sin(posicion / 62 + semilla * 3 + lado) * 10 + Math.sin(posicion / 23 + lado * 2 + semilla) * 5;
    return 16 + onda * 0.8 + azar(Math.round(posicion), semilla + lado) * 9;
  };
  const puntos = [];
  for (let x = 14; x <= ancho - 14; x += PASO_DEL_RASGADO) {
    puntos.push([x, desvio(x, 1)]);
  }
  for (let y = 24; y <= alto - 24; y += PASO_DEL_RASGADO * 2) {
    puntos.push([ancho - desvio(y, 2) * 0.45, y]);
  }
  for (let x = ancho - 14; x >= 14; x -= PASO_DEL_RASGADO) {
    puntos.push([x, alto - desvio(x, 3)]);
  }
  for (let y = alto - 24; y >= 24; y -= PASO_DEL_RASGADO * 2) {
    puntos.push([desvio(y, 4) * 0.45, y]);
  }
  return `M${puntos.map(([x, y]) => `${x.toFixed(1)} ${y.toFixed(1)}`).join('L')}Z`;
};

const CintaAdhesiva = ({x, y, giro, ancho = 190}) => (
  <div
    style={{
      position: 'absolute',
      left: x,
      top: y,
      width: ancho,
      height: 58,
      background: 'rgba(122, 214, 209, 0.78)',
      transform: `rotate(${giro}deg)`,
      clipPath: 'polygon(0 0, 3% 20%, 0 40%, 3% 60%, 0 80%, 2% 100%, 98% 100%, 100% 80%, 97% 60%, 100% 40%, 97% 20%, 100% 0)',
    }}
  />
);

const Sujecion = ({tipo, ancho, alto}) => {
  if (tipo === 'clip') {
    return <Icono nombre="paperclip" tamano={120} color={colores.oscuro} grosor={1.7} estilo={{position: 'absolute', left: ancho * 0.72, top: -46, transform: 'rotate(150deg)'}} />;
  }
  if (tipo === 'cinta') {
    return (
      <>
        <CintaAdhesiva x={-60} y={24} giro={-42} />
        <CintaAdhesiva x={ancho - 130} y={alto - 84} giro={-42} />
      </>
    );
  }
  if (tipo === 'alfiler') {
    return <Icono nombre="map-pin" tamano={110} color="#ffffff" relleno={colores.oscuro} grosor={1.4} estilo={{position: 'absolute', left: ancho / 2 - 55, top: -64}} />;
  }
  throw new Error(`La sujeción «${tipo}» no existe: clip, cinta o alfiler.`);
};

const MapaDePapel = ({contenido, ancho, alto}) => {
  const {graficos} = usePieza();
  const color = useColor();
  const cuadro = useCurrentFrame();
  const vista = {...contenido.vista, x: ancho / 2, y: alto / 2};
  const trazo = (anillo) => anillo.map((punto) => proyectar(punto, vista).join(',')).join(' ');
  let destacadas = [];
  if (contenido.destacadas !== undefined) {
    destacadas = contenido.destacadas;
  }
  const relleno = (codigo) => {
    if (destacadas.includes(codigo)) {
      return color(contenido.color);
    }
    return '#fbf8f2';
  };
  const capas = [];
  if (contenido.capa !== undefined) {
    capas.push({puntos: graficos.capas[contenido.capa], color: colores.oscuro, radio: contenido.radio || 5, opacidad: 0.85, progreso: (cuadro - 10) / 36});
  }
  let poligonos = [];
  if (contenido.poligonos !== undefined) {
    poligonos = contenido.poligonos;
  }
  return (
    <>
      <rect width={ancho} height={alto} fill="#bccfd6" />
      {Object.entries(provincias).map(([codigo, provincia]) =>
        provincia.anillos.map((anillo, indice) => (
          <polygon key={`${codigo}-${indice}`} points={trazo(anillo)} fill={relleno(codigo)} stroke="#a65fb5" strokeWidth={2.5} strokeLinejoin="round" />
        )),
      )}
      {poligonos.map((nombre, posicion) =>
        graficos.poligonos[nombre].map((anillo, indice) => (
          <polygon key={`${nombre}-${indice}`} points={trazo(anillo)} fill={color(['a0', 'amarillo', 'a1', 'a2'][posicion % 4])} fillOpacity={0.75} stroke={colores.oscuro} strokeWidth={3} />
        )),
      )}
      {capas.length > 0 && (
        <foreignObject width={ancho} height={alto}>
          <MapaPuntos capas={capas} vista={vista} ancho={ancho} alto={alto} />
        </foreignObject>
      )}
    </>
  );
};

const ContenidoDePapel = ({contenido, ancho, alto}) => {
  const {imagen} = usePieza();
  const cuadro = useCurrentFrame();
  if (contenido.tipo === 'mapa') {
    return <MapaDePapel contenido={contenido} ancho={ancho} alto={alto} />;
  }
  if (contenido.tipo === 'imagen') {
    let escala = 1;
    if (contenido.escala !== undefined) {
      escala = contenido.escala;
    }
    return (
      <foreignObject width={ancho} height={alto}>
        <Img src={staticFile(imagen)} style={{width: ancho, height: alto, objectFit: 'cover', objectPosition: contenido.foco, transformOrigin: contenido.foco, transform: `scale(${escala + cuadro * 0.0006})`}} />
      </foreignObject>
    );
  }
  throw new Error(`El contenido «${contenido.tipo}» no existe: mapa o imagen.`);
};

const anchoDeRotulo = (rotulo) => Math.min(Math.max(rotulo.length * 31 + 150, 480), 960);

/** Hojas de papel rasgado con un mapa o un recorte de la foto adentro. */
export const Papeles = ({items}) => {
  const momentos = useMomentos(items);
  return items.map((item, posicion) => {
    const {ancho, alto} = item;
    const contorno = contornoRasgado(ancho, alto, posicion + ancho / 100);
    let giro = 0;
    if (item.giro !== undefined) {
      giro = item.giro;
    }
    let origen = 'abajo';
    if (item.origen !== undefined) {
      origen = item.origen;
    }
    return (
      <Entra key={`${item.x}-${item.y}`} desde={momentos[posicion]} origen={origen} x={item.x} y={item.y} ancho={ancho} giro={giro} flota={4}>
        <svg width={ancho} height={alto} style={{display: 'block', overflow: 'visible', filter: 'drop-shadow(0 20px 26px rgba(0,0,0,0.42))'}}>
          <clipPath id={`papel-${posicion}-${ancho}`}><path d={contorno} /></clipPath>
          <path d={contorno} fill="#ffffff" stroke="#ffffff" strokeWidth={12} strokeLinejoin="round" />
          <g clipPath={`url(#papel-${posicion}-${ancho})`}>
            <ContenidoDePapel contenido={item.contenido} ancho={ancho} alto={alto} />
          </g>
        </svg>
        {item.sujecion && <Sujecion tipo={item.sujecion} ancho={ancho} alto={alto} />}
        {item.rotulo && (
          <div style={{position: 'absolute', left: (ancho - anchoDeRotulo(item.rotulo)) / 2, width: anchoDeRotulo(item.rotulo), top: alto - 56, height: 104}}>
            <Forma nombre="franja_titulo" color={colores.principal} estilo={{left: 0, top: 0, width: anchoDeRotulo(item.rotulo), height: 104}} />
            <div style={{position: 'relative', textAlign: 'center', fontFamily: fuente, fontSize: 50, fontWeight: 800, lineHeight: '96px', color: colores.blanco, whiteSpace: 'nowrap'}}>{item.rotulo}</div>
          </div>
        )}
      </Entra>
    );
  });
};

/** Recorte de la foto de publicación como copia en papel, con un acercamiento al detalle pedido. */
export const Copia = ({foco = '50% 50%', escala = 1.1, x = 100, y = 470, ancho = 880, alto = 640, giro = -2, epigrafe, desde = 2}) => {
  const {imagen} = usePieza();
  const cuadro = useCurrentFrame();
  return (
    <Entra desde={desde} origen="abajo" x={x} y={y} ancho={ancho} giro={giro} flota={5}>
      <div style={{background: '#ffffff', padding: '22px 22px 0', boxSizing: 'border-box', boxShadow: '0 26px 60px rgba(0,0,0,0.42)'}}>
        <div style={{width: ancho - 44, height: alto, overflow: 'hidden'}}>
          <Img src={staticFile(imagen)} style={{width: '100%', height: '100%', objectFit: 'cover', objectPosition: foco, transformOrigin: foco, transform: `scale(${escala + cuadro * 0.0007})`}} />
        </div>
        <div style={{minHeight: 44, padding: '14px 10px 20px', color: TINTA, fontSize: 44, fontWeight: 600, textAlign: 'center', lineHeight: 1.18}}>{epigrafe}</div>
      </div>
      <CintaAdhesiva x={ancho / 2 - 110} y={-30} giro={-4} ancho={220} />
    </Entra>
  );
};

/** Láminas en perspectiva que caen una sobre otra: fuentes que se combinan en una medida. */
export const Capas = ({items, resultado, y = 480}) => {
  const momentos = useMomentos(items);
  const cuadro = useCurrentFrame();
  const color = useColor();
  let altoDisponible = 580;
  if (resultado !== undefined) {
    altoDisponible = 490;
  }
  const separacion = Math.min(165, altoDisponible / items.length);
  const base = y + 60 + items.length * separacion;
  return (
    <>
      {items.map((item, posicion) => {
        const tono = color(colorEnOrden(item, posicion));
        const caida = tramo(cuadro, momentos[posicion], momentos[posicion] + 16);
        const altura = base - posicion * separacion - (1 - caida) * 420;
        return (
          <React.Fragment key={item.texto}>
            <svg width={1080} height={1920} style={{position: 'absolute', opacity: caida}}>
              <g transform={`translate(300 ${altura})`}>
                <path d="M0 -105 L240 0 L0 105 L-240 0 Z" fill={tono} fillOpacity={0.86} stroke="#ffffff" strokeWidth={5} strokeLinejoin="round" />
                <path d="M-160 -35 L80 70 M-80 -70 L160 35 M-160 35 L80 -70 M-80 70 L160 -35" stroke="rgba(255,255,255,0.5)" strokeWidth={3} />
              </g>
            </svg>
            <Entra desde={momentos[posicion] + 8} origen="derecha" x={565} y={altura - 58} ancho={470} flota={0} estilo={{display: 'flex', alignItems: 'center', gap: 20, minHeight: 116, fontSize: 48, fontWeight: 700, lineHeight: 1.12, textShadow: SOMBRA}}>
              {item.icono && <IconoEnCirculo nombre={item.icono} diametro={92} fondo={tono} />}
              {item.texto}
            </Entra>
          </React.Fragment>
        );
      })}
      {resultado && (
        <Entra desde={momentos[items.length - 1] + 22} origen="centro" x={120} y={base + 140} ancho={840} estilo={{textAlign: 'center'}}>
          <Forma nombre="franja_titulo" color={colores.principal} estilo={{left: 0, top: 0, width: 840, height: 116}} />
          <div style={{position: 'relative', fontSize: 56, fontWeight: 800, lineHeight: '106px', whiteSpace: 'nowrap'}}>{resultado}</div>
        </Entra>
      )}
    </>
  );
};

const Ventana = ({x, y, encendida}) => <rect x={x} y={y} width={44} height={54} rx={5} fill={encendida} />;

/** Una cuadra: casas, vereda y calzada. Lo que se nombra aparece en su lugar. */
export const Calle = ({muestra = [], y = 520}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const momentos = useMomentos(muestra.concat([{}]));
  const presencia = (nombre) => {
    const posicion = muestra.findIndex((item) => item.elemento === nombre);
    if (posicion === -1) {
      return 0;
    }
    return tramo(cuadro, momentos[posicion], momentos[posicion] + 16);
  };
  const luz = presencia('luz');
  const pavimento = presencia('pavimento');
  const colectivo = presencia('colectivo');
  const camion = presencia('camion');
  const telefono = presencia('telefono');
  let ventana = '#36505e';
  if (luz > 0.5) {
    ventana = '#ffd970';
  }
  const casas = [
    {x: 30, ancho: 230, alto: 250, color: color('a0')},
    {x: 280, ancho: 210, alto: 360, color: color('a1')},
    {x: 510, ancho: 250, alto: 290, color: color('a2')},
    {x: 780, ancho: 270, alto: 400, color: color('a0')},
  ];
  const suelo = y + 440;
  return (
    <svg width={1080} height={1920} style={{position: 'absolute'}}>
      {casas.map((casa) => (
        <g key={casa.x}>
          <rect x={casa.x} y={suelo - casa.alto} width={casa.ancho} height={casa.alto} fill={casa.color} opacity={0.9} rx={8} />
          <path d={`M${casa.x - 16} ${suelo - casa.alto} L${casa.x + casa.ancho / 2} ${suelo - casa.alto - 70} L${casa.x + casa.ancho + 16} ${suelo - casa.alto} Z`} fill="#0d2c3a" />
          <rect x={casa.x + casa.ancho / 2 - 34} y={suelo - 120} width={68} height={120} fill="#0d2c3a" rx={6} />
          <Ventana x={casa.x + 28} y={suelo - casa.alto + 40} encendida={ventana} />
          <Ventana x={casa.x + casa.ancho - 72} y={suelo - casa.alto + 40} encendida={ventana} />
        </g>
      ))}
      <rect x={0} y={suelo} width={1080} height={46} fill="#c9d4d8" />
      <rect x={0} y={suelo + 46} width={1080} height={190} fill="#8a6f52" />
      <rect x={0} y={suelo + 46} width={1080 * pavimento} height={190} fill="#4a5862" />
      {Array.from({length: 7}, (_, indice) => (
        <rect key={indice} x={40 + indice * 160} y={suelo + 134} width={86} height={12} rx={4} fill="#f4d35e" opacity={pavimento} />
      ))}
      <g opacity={luz}>
        {[150, 500, 865].map((x) => (
          <g key={x}>
            <path d={`M${x + 70} ${suelo - 420} L${x - 60} ${suelo + 40} L${x + 200} ${suelo + 40} Z`} fill="#ffe08a" opacity={0.28} />
            <path d={`M${x} ${suelo + 20} V${suelo - 430} Q${x} ${suelo - 460} ${x + 60} ${suelo - 450}`} fill="none" stroke="#e8eef0" strokeWidth={12} strokeLinecap="round" />
            <rect x={x + 44} y={suelo - 458} width={60} height={26} rx={12} fill="#ffe08a" />
          </g>
        ))}
      </g>
      <g opacity={telefono} transform={`translate(400 ${suelo - 190})`}>
        <rect x={0} y={0} width={104} height={200} rx={14} fill="#e8622c" />
        <rect x={14} y={24} width={76} height={110} rx={6} fill="#ffe9dc" />
        <foreignObject x={22} y={46} width={64} height={64}><Icono nombre="phone" tamano={60} color="#c24a18" /></foreignObject>
      </g>
      <g transform={`translate(${-420 + 560 * colectivo + (cuadro % 6) * 0.6} ${suelo + 26})`} opacity={Math.min(colectivo * 3, 1)}>
        <rect x={0} y={0} width={370} height={140} rx={22} fill="#e23d3d" />
        {[24, 104, 184, 264].map((x) => <rect key={x} x={x} y={22} width={66} height={50} rx={8} fill="#d7f0fa" />)}
        <circle cx={80} cy={142} r={30} fill="#16252d" /><circle cx={290} cy={142} r={30} fill="#16252d" />
      </g>
      <g transform={`translate(${1100 - 460 * camion} ${suelo + 16})`} opacity={Math.min(camion * 3, 1)}>
        <rect x={100} y={0} width={270} height={150} rx={18} fill="#3aa76d" />
        <path d="M100 40 H40 Q14 40 10 80 V150 H100 Z" fill="#2b7d51" />
        <rect x={34} y={58} width={50} height={40} rx={6} fill="#d7f0fa" />
        <circle cx={60} cy={152} r={28} fill="#16252d" /><circle cx={300} cy={152} r={28} fill="#16252d" />
      </g>
    </svg>
  );
};

const PERFIL = [[0, 0.02], [0.06, 0.03], [0.14, 0.05], [0.22, 0.09], [0.3, 0.07], [0.38, 0.16], [0.46, 0.12], [0.54, 0.24], [0.6, 0.2], [0.67, 0.42], [0.72, 0.36], [0.79, 0.68], [0.83, 0.6], [0.89, 1], [0.94, 0.74], [1, 0.82]];

/** Corte del relieve, de la costa a la cordillera, con marcas de altura. */
export const Relieve = ({marcas, piso = 1230, alto = 620}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentos(marcas);
  const color = useColor();
  const avance = tramo(cuadro, 0, 46);
  const vertices = PERFIL.map(([x, altura]) => [1080 * (1 - x), piso - alto * altura]);
  const linea = vertices.map((vertice) => vertice.join(' ')).join('L');
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        <clipPath id="avance-del-relieve"><rect x={1080 * (1 - avance)} y={0} width={1080 * avance} height={1920} /></clipPath>
        <g clipPath="url(#avance-del-relieve)">
          <path d={`M${linea}L0 ${piso + 60}L1080 ${piso + 60}Z`} fill={color('a1')} opacity={0.4} transform="translate(60 60)" />
          <path d={`M${linea}L0 ${piso + 60}L1080 ${piso + 60}Z`} fill={color('a0')} />
          <path d={`M${linea}`} fill="none" stroke="#ffffff" strokeWidth={8} strokeLinejoin="round" />
          <path d={`M${1080 * 0.17 - 34} ${piso - alto * 0.72} L${1080 * 0.11} ${piso - alto} L${1080 * 0.06 + 14} ${piso - alto * 0.8} L${1080 * 0.09} ${piso - alto * 0.83} L${1080 * 0.115} ${piso - alto * 0.76} L${1080 * 0.14} ${piso - alto * 0.8} Z`} fill="#ffffff" />
        </g>
        <rect x={0} y={piso + 50} width={1080} height={26} fill={colores.principal} opacity={0.75} />
      </svg>
      {marcas.map((marca, posicion) => (
        <Entra key={marca.nombre} desde={momentos[posicion]} origen="centro" x={marca.x} y={marca.y} ancho={marca.ancho || 420} estilo={{background: 'rgba(8,26,36,0.88)', borderRadius: 22, padding: '14px 24px', boxSizing: 'border-box'}}>
          <div style={{fontSize: 44, fontWeight: 600, lineHeight: 1.14}}>{marca.nombre}</div>
          <div style={{fontSize: 70, fontWeight: 800, color: colores.amarillo, lineHeight: 1.1}}>{marca.texto}</div>
        </Entra>
      ))}
    </>
  );
};

const Arbol = ({x, y, tamano, color, caida}) => (
  <g transform={`translate(${x} ${y}) rotate(${caida * 82}) scale(${tamano / 100})`} opacity={1 - caida * 0.75}>
    <path d="M-7 4 L-5 -40 L-24 -58 L-18 -64 L0 -48 L18 -66 L24 -60 L6 -40 L8 4 Z" fill="#7a5a3c" />
    <path d="M-52 -58 Q-60 -84 -34 -88 Q-26 -114 2 -108 Q30 -118 38 -90 Q62 -84 50 -58 Q26 -46 0 -54 Q-28 -46 -52 -58 Z" fill={color} />
  </g>
);

const COLUMNAS_DE_ARBOLES = 9;
const FILAS_DE_ARBOLES = 7;

/** Monte del que caen árboles hasta dejar la proporción pedida. */
export const Bosque = ({caidos, y = 470, desde = 22, rotulo, texto, base}) => {
  const cuadro = useCurrentFrame();
  const color = useColor();
  const total = COLUMNAS_DE_ARBOLES * FILAS_DE_ARBOLES;
  const avance = tramo(cuadro, desde, desde + 60) * caidos * total;
  const orden = Array.from({length: total}, (_, indice) => indice).sort((uno, otro) => azar(uno, 5) - azar(otro, 5));
  return (
    <>
      <svg width={1080} height={1920} style={{position: 'absolute'}}>
        {Array.from({length: total}, (_, indice) => {
          const columna = indice % COLUMNAS_DE_ARBOLES;
          const fila = Math.floor(indice / COLUMNAS_DE_ARBOLES);
          const lugar = orden.indexOf(indice);
          const caida = Math.min(Math.max(avance - lugar, 0), 1);
          let tono = color('a0');
          if (azar(indice, 2) > 0.55) {
            tono = color('a1');
          }
          return <Arbol key={indice} x={100 + columna * 110 + (azar(indice, 1) - 0.5) * 34} y={y + fila * 82 + 40} tamano={104} color={tono} caida={caida} />;
        })}
      </svg>
      <Entra desde={desde + 34} origen="cerca" x={60} y={y + 575} ancho={960} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
        <span style={{fontSize: 120, fontWeight: 800, lineHeight: 1.05, color: colores.amarillo}}>{texto}</span>
        <div style={{fontSize: 50, fontWeight: 700, lineHeight: 1.16}}>{rotulo}</div>
        {base && <div style={{fontSize: 40, lineHeight: 1.2, marginTop: 8}}>{base}</div>}
      </Entra>
    </>
  );
};

const GOTAS = 46;

/** Lluvia sobre dos lugares, con caída proporcional a la precipitación anual. */
export const Lluvia = ({items, y = 470, alto = 580}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentos(items);
  const color = useColor();
  const maximo = Math.max(...items.map((item) => item.valor));
  const ancho = 420;
  return items.map((item, posicion) => {
    const x = 80 + posicion * 500;
    const tono = color(colorEnOrden(item, posicion));
    const gotas = Math.max(Math.round((item.valor / maximo) * GOTAS), 1);
    const nivel = (item.valor / maximo) * (alto - 170) * tramo(cuadro, momentos[posicion], momentos[posicion] + 70);
    return (
      <React.Fragment key={item.nombre}>
        <Entra desde={momentos[posicion]} origen="abajo" x={x} y={y} ancho={ancho} flota={0}>
          <svg width={ancho} height={alto} style={{overflow: 'hidden', borderRadius: 34}}>
            <rect width={ancho} height={alto} fill="rgba(8,26,36,0.62)" />
            <rect x={0} y={alto - nivel} width={ancho} height={nivel} fill={tono} opacity={0.85} />
            {Array.from({length: gotas}, (_, indice) => {
              const recorrido = (cuadro * 13 + azar(indice, posicion + 3) * alto) % alto;
              return <path key={indice} d={`M${azar(indice, posicion + 9) * ancho} ${recorrido} l-9 34`} stroke="#d7f0fa" strokeWidth={6} strokeLinecap="round" opacity={0.75} />;
            })}
          </svg>
        </Entra>
        <Entra desde={momentos[posicion] + 10} origen="cerca" x={x - 20} y={y + alto + 18} ancho={ancho + 40} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
          <div style={{fontSize: 70, fontWeight: 800, color: colores.amarillo, lineHeight: 1.1}}>{item.texto}</div>
          <div style={{fontSize: 44, fontWeight: 600, lineHeight: 1.15}}>{item.nombre}</div>
        </Entra>
      </React.Fragment>
    );
  });
};

/** Termómetros con la temperatura de cada lugar. */
export const Termometros = ({items, y = 480, alto = 560, minimo = -8, maximo = 30}) => {
  const cuadro = useCurrentFrame();
  const momentos = useMomentos(items);
  const color = useColor();
  const paso = 960 / items.length;
  return items.map((item, posicion) => {
    const centro = 60 + paso * (posicion + 0.5);
    const avance = tramo(cuadro, momentos[posicion], momentos[posicion] + 30);
    const lleno = ((item.valor - minimo) / (maximo - minimo)) * (alto - 120) * avance;
    const tono = color(colorEnOrden(item, posicion));
    return (
      <React.Fragment key={item.nombre}>
        <svg width={1080} height={1920} style={{position: 'absolute', opacity: Math.min(avance * 4, 1)}}>
          <rect x={centro - 38} y={y} width={76} height={alto - 60} rx={38} fill="rgba(255,255,255,0.22)" stroke="#ffffff" strokeWidth={6} />
          <circle cx={centro} cy={y + alto - 60} r={66} fill={tono} stroke="#ffffff" strokeWidth={6} />
          <rect x={centro - 20} y={y + alto - 90 - lleno} width={40} height={lleno + 40} rx={20} fill={tono} />
        </svg>
        <Entra desde={momentos[posicion] + 8} origen="cerca" x={centro - paso / 2} y={y + alto + 26} ancho={paso} flota={0} estilo={{textAlign: 'center', textShadow: SOMBRA}}>
          <div style={{fontSize: 74, fontWeight: 800, color: colores.amarillo, lineHeight: 1.1, whiteSpace: 'nowrap'}}>{item.texto}</div>
          <div style={{fontSize: 44, fontWeight: 600, lineHeight: 1.14, padding: '0 10px'}}>{item.nombre}</div>
        </Entra>
      </React.Fragment>
    );
  });
};

/** Nombres reales que pasan por detrás, como segunda capa en movimiento. */
export const Pasacintas = ({textos, y = 1590, velocidad = 4.5, sentido = -1}) => {
  const cuadro = useCurrentFrame();
  let desplazamiento = -cuadro * velocidad;
  if (sentido > 0) {
    desplazamiento = -2600 + cuadro * velocidad;
  }
  return (
    <div style={{position: 'absolute', top: y, left: desplazamiento, display: 'flex', gap: 54, whiteSpace: 'nowrap', fontFamily: fuente, fontSize: 46, fontWeight: 600, color: colores.blanco, opacity: 0.62}}>
      {[...textos, ...textos, ...textos].map((texto, posicion) => <span key={posicion}>{texto}</span>)}
    </div>
  );
};

/** Señales de calle con los nombres que recibe una misma función en distintos lugares. */
export const Senales = ({items, x = 540, y = 470, separacion = 168}) => {
  const momentos = useMomentos(items);
  const color = useColor();
  const alto = useEntrada(0) * (items.length * separacion + 90);
  return (
    <>
      <div style={{position: 'absolute', left: x - 13, top: y - 20, width: 26, height: alto, borderRadius: 12, background: 'linear-gradient(90deg, #8fa3ad, #dfe8ec, #8fa3ad)'}} />
      {items.map((item, posicion) => {
        const haciaLaDerecha = posicion % 2 === 0;
        let izquierda = x - 520;
        let forma = 'polygon(7% 0, 100% 0, 100% 100%, 7% 100%, 0 50%)';
        let origen = 'izquierda';
        if (haciaLaDerecha) {
          izquierda = x - 120;
          forma = 'polygon(0 0, 93% 0, 100% 50%, 93% 100%, 0 100%)';
          origen = 'derecha';
        }
        return (
          <Entra key={item.texto} desde={momentos[posicion]} origen={origen} x={izquierda} y={y + posicion * separacion} ancho={640} flota={3}>
            <div style={{clipPath: forma, background: color(colorEnOrden(item, posicion)), color: TINTA, height: 130, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: '0 50px', textAlign: 'center'}}>
              <span style={{fontSize: 52, fontWeight: 800, lineHeight: 1.08}}>{item.texto}</span>
              {item.detalle && <span style={{fontSize: 38, fontWeight: 600, lineHeight: 1.1}}>{item.detalle}</span>}
            </div>
          </Entra>
        );
      })}
    </>
  );
};

/** Título de escena en uno de tres estilos, tomados de los reels y de las placas ya publicadas. */
export const TituloDeEscena = ({texto, estilo}) => {
  const cuadro = useCurrentFrame();
  const entrada = useEntrada(0);
  const despliegue = tramo(cuadro, 0, 12);
  if (estilo === 'placa') {
    const ancho = Math.min(230 + texto.length * 43, 1010);
    return (
      <div style={{position: 'absolute', top: 268, left: -40, width: ancho, height: 124}}>
        <Forma nombre="franja_titulo" color={colores.principal} estilo={{left: 0, top: 0, width: ancho * despliegue, height: 124}} />
        <div style={{position: 'absolute', left: 110, top: 0, fontFamily: fuente, fontSize: 62, fontWeight: 800, lineHeight: '116px', color: colores.blanco, textTransform: 'uppercase', whiteSpace: 'nowrap', opacity: tramo(cuadro, 6, 14)}}>{texto}</div>
      </div>
    );
  }
  if (estilo === 'etiqueta') {
    return (
      <div style={{position: 'absolute', top: 290, left: 0, width: 1080, display: 'flex', justifyContent: 'center'}}>
        <div style={{background: colores.amarillo, color: TINTA, fontFamily: FUENTE_DE_ETIQUETA, fontSize: 58, lineHeight: 1.1, padding: '16px 34px', whiteSpace: 'nowrap', transform: `rotate(${-2 * entrada}deg) scale(${0.5 + entrada * 0.5})`, boxShadow: '0 14px 32px rgba(0,0,0,0.3)'}}>{texto}</div>
      </div>
    );
  }
  if (estilo === 'pincel') {
    const ancho = Math.min(280 + texto.length * 42, 1000);
    return (
      <div style={{position: 'absolute', top: 278, left: 540 - ancho / 2, width: ancho, height: 116}}>
        <Forma nombre="franja_titulo" color={colores.oscuro} estilo={{left: 0, top: 0, width: ancho * despliegue, height: 116}} />
        <div style={{position: 'relative', textAlign: 'center', fontFamily: fuente, fontSize: 68, fontWeight: 800, lineHeight: '106px', color: colores.blanco, whiteSpace: 'nowrap', transform: `scale(${0.7 + entrada * 0.3})`}}>{texto}</div>
      </div>
    );
  }
  throw new Error(`El estilo de título «${estilo}» no existe: placa, etiqueta o pincel.`);
};
