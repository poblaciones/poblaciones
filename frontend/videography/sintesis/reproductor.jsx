/** Reproductor de una síntesis: reloj, sonido y controles. Expone la interfaz pública «SintesisDePoblaciones». */
import React, {render, useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState} from 'react';
import {ConVideo, registrarEstaticos} from '../motor/remotion';
import {Sintesis, tiemposDe} from './Sintesis';
import {Sonido} from './sonido';
import '../motor/fuentes.css';
import './reproductor.css';

const FPS = 30;
const ANCHO = 1080;
const ALTO = 1920;
const SEGUNDOS_DE_FUNDIDO = 2;

const totalDe = (escenas) => {
  const ultima = escenas[escenas.length - 1];
  return ultima.desde + ultima.cuadros;
};

const useReloj = (total, enMarcha, sonido, alTerminar) => {
  const [cuadro, setCuadro] = useState(0);
  const posicion = useRef(0);
  useEffect(() => {
    if (!enMarcha) {
      return undefined;
    }
    let pedido = 0;
    let anterior = performance.now();
    const avanzar = (ahora) => {
      // Una pestaña en segundo plano no recibe cuadros: al volver, el reloj no salta. Con sonido, manda lo que se está oyendo.
      const transcurrido = Math.min(ahora - anterior, 250);
      anterior = ahora;
      let siguiente = posicion.current + (transcurrido / 1000) * FPS;
      if (sonido.suena()) {
        siguiente = sonido.segundo() * FPS;
      }
      posicion.current = Math.min(siguiente, total - 1);
      setCuadro(Math.floor(posicion.current));
      if (posicion.current >= total - 1) {
        alTerminar();
      } else {
        pedido = requestAnimationFrame(avanzar);
      }
    };
    pedido = requestAnimationFrame(avanzar);
    return () => cancelAnimationFrame(pedido);
  }, [enMarcha, total, sonido, alTerminar]);
  const irA = useCallback((destino) => {
    posicion.current = Math.min(Math.max(destino, 0), total - 1);
    setCuadro(Math.floor(posicion.current));
    if (sonido.suena()) {
      sonido.sonarDesde(posicion.current / FPS);
    }
  }, [total, sonido]);
  return [cuadro, irA, posicion];
};

const useEscala = () => {
  const marco = useRef(null);
  const [escala, setEscala] = useState(0);
  useLayoutEffect(() => {
    const medir = () => setEscala(marco.current.clientWidth / ANCHO);
    const observador = new ResizeObserver(medir);
    observador.observe(marco.current);
    medir();
    return () => observador.disconnect();
  }, []);
  return [marco, escala];
};

const useSonido = (sonido, enMarcha, conSonido, posicion, cuadro, total) => {
  useEffect(() => () => sonido.cerrar(), [sonido]);
  useEffect(() => {
    if (enMarcha && conSonido) {
      sonido.iniciar(() => posicion.current / FPS);
    } else {
      sonido.detener();
    }
  }, [enMarcha, conSonido, sonido]);
  useEffect(() => {
    const restante = (total - cuadro) / FPS;
    sonido.ajustarMusica(Math.min(restante / SEGUNDOS_DE_FUNDIDO, 1), cuadro / FPS);
  }, [cuadro, total, sonido, conSonido]);
};

const TRAZOS = {
  reproducir: <path d="M7 4.5v15l12-7.5z" fill="currentColor" stroke="none" />,
  pausar: <path d="M7 5v14M17 5v14" strokeWidth="4" />,
  repetir: <path d="M4 12a8 8 0 1 0 2.6-5.9M4 4v5h5" />,
  con_sonido: <path d="M4 9.5v5h3.5L12 19V5L7.5 9.5zM16 9a4 4 0 0 1 0 6M18.7 6.5a8 8 0 0 1 0 11" />,
  sin_sonido: <path d="M4 9.5v5h3.5L12 19V5L7.5 9.5zM16 9.5l5 5M21 9.5l-5 5" />,
};

const Boton = ({trazo, rotulo, visible, alPulsar}) => (
  <button type="button" class="sintesis-boton" aria-label={rotulo} title={rotulo} onClick={alPulsar}>
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">{TRAZOS[trazo]}</svg>
    {visible && <span>{rotulo}</span>}
  </button>
);

// Por debajo de este desplazamiento, apretar y soltar es un clic sobre la escena y no un arrastre.
const PIXELES_DE_ARRASTRE = 4;

/** El cuadro que corresponde a una posición horizontal de la barra. */
const cuadroEn = (barra, escenas, x) => {
  const tramos = [...barra.children];
  let posicion = tramos.findIndex((tramo) => x < tramo.getBoundingClientRect().right);
  if (posicion === -1) {
    posicion = tramos.length - 1;
  }
  const {left, width} = tramos[posicion].getBoundingClientRect();
  const avance = Math.min(Math.max((x - left) / width, 0), 1);
  const escena = escenas[posicion];
  return {escena, cuadro: escena.desde + avance * escena.cuadros};
};

const useArrastre = (escenas, irA, enMarcha, reproducir) => {
  const arrastre = useRef(null);
  const total = totalDe(escenas);
  const apretar = (evento) => {
    if (evento.button === 0) {
      evento.currentTarget.setPointerCapture(evento.pointerId);
      arrastre.current = {inicio: evento.clientX, seMovio: false, estabaEnMarcha: enMarcha};
    }
  };
  const mover = (evento) => {
    if (arrastre.current !== null) {
      if (Math.abs(evento.clientX - arrastre.current.inicio) >= PIXELES_DE_ARRASTRE) {
        arrastre.current.seMovio = true;
      }
      if (arrastre.current.seMovio) {
        const {cuadro} = cuadroEn(evento.currentTarget, escenas, evento.clientX);
        // No se llega al último cuadro: al arrastrar, la pieza no se da por terminada.
        irA(Math.min(cuadro, total - 2));
        // Si quedó quieto en el final y la pieza terminó, al volver atrás sigue reproduciendo.
        if (arrastre.current.estabaEnMarcha) {
          reproducir();
        }
      }
    }
  };
  const soltar = (evento) => {
    if (arrastre.current !== null) {
      if (!arrastre.current.seMovio) {
        irA(cuadroEn(evento.currentTarget, escenas, evento.clientX).escena.desde);
      }
      arrastre.current = null;
    }
  };
  const cancelar = () => {
    arrastre.current = null;
  };
  return {onPointerDown: apretar, onPointerMove: mover, onPointerUp: soltar, onPointerCancel: cancelar};
};

const BarraDeEscenas = ({escenas, cuadro, irA, enMarcha, reproducir}) => {
  const gestos = useArrastre(escenas, irA, enMarcha, reproducir);
  // Con el puntero resuelve el arrastre; el clic queda para el teclado, que no informa cantidad de pulsaciones.
  const elegirConTeclado = (evento, escena) => {
    if (evento.detail === 0) {
      irA(escena.desde);
    }
  };
  return (
    <div class="sintesis-barra" {...gestos}>
      {escenas.map((escena, posicion) => {
        const avance = Math.min(Math.max((cuadro - escena.desde) / escena.cuadros, 0), 1);
        return (
          <button type="button" key={escena.escena} style={{flexGrow: escena.cuadros}} aria-label={`Ir a la escena ${posicion + 1}`}
            onClick={(evento) => elegirConTeclado(evento, escena)}>
            <span style={{width: `${avance * 100}%`}} />
          </button>
        );
      })}
    </div>
  );
};

const MILISEGUNDOS_SIN_USO = 3000;

/** Los controles aparecen al usarlos y, si no se los sigue usando, se ocultan solos. */
const useControlesDespiertos = () => {
  const [despiertos, setDespiertos] = useState(false);
  const espera = useRef(0);
  const despertar = useCallback((seQuedan) => {
    clearTimeout(espera.current);
    setDespiertos(true);
    if (!seQuedan) {
      espera.current = setTimeout(() => setDespiertos(false), MILISEGUNDOS_SIN_USO);
    }
  }, []);
  const dormir = useCallback(() => {
    clearTimeout(espera.current);
    setDespiertos(false);
  }, []);
  useEffect(() => () => clearTimeout(espera.current), []);
  return {despiertos, despertar, dormir};
};

const gestosDeControles = ({despiertos, despertar, dormir}) => {
  const alMover = (evento) => {
    if (evento.pointerType === 'mouse') {
      // Con el puntero detenido sobre un control, no se ocultan.
      despertar(evento.target.closest('button, .sintesis-barra') !== null);
    } else if (despiertos) {
      despertar(false);
    }
  };
  const alSoltar = (evento) => {
    if (evento.pointerType !== 'mouse' && evento.target.closest('button') !== null) {
      despertar(false);
    }
  };
  // Al levantar el dedo también se informa una salida, que no tiene que ocultarlos.
  const alSalir = (evento) => {
    if (evento.pointerType === 'mouse') {
      dormir();
    }
  };
  return {onPointerMove: alMover, onPointerUp: alSoltar, onPointerLeave: alSalir};
};

const Reproductor = ({guion, opciones}) => {
  const escenas = useMemo(() => tiemposDe(guion, FPS), [guion]);
  const total = totalDe(escenas);
  const [enMarcha, setEnMarcha] = useState(opciones.comenzar === true);
  const [conSonido, setConSonido] = useState(opciones.sonido === true);
  const alTerminar = useCallback(() => {
    setEnMarcha(false);
    if (opciones.alTerminar !== undefined) {
      opciones.alTerminar();
    }
  }, [opciones]);
  const sonidoDeLaPieza = useMemo(() => new Sonido(opciones.musica, opciones.locucion), [guion]);
  const [cuadro, irA, posicion] = useReloj(total, enMarcha, sonidoDeLaPieza, alTerminar);
  const [marco, escala] = useEscala();
  useSonido(sonidoDeLaPieza, enMarcha, conSonido, posicion, cuadro, total);
  const termino = cuadro >= total - 1;

  useEffect(() => {
    if (opciones.alMontar !== undefined) {
      opciones.alMontar({irA, reproducir: () => setEnMarcha(true), pausar: () => setEnMarcha(false), total, escenas});
    }
  }, [guion]);

  const actual = escenas.findIndex((escena) => cuadro < escena.desde + escena.cuadros);
  useEffect(() => {
    if (opciones.alCambiarDeEscena !== undefined) {
      opciones.alCambiarDeEscena(actual);
    }
  }, [actual]);

  const alternar = () => {
    if (termino) {
      irA(0);
      setEnMarcha(true);
    } else {
      setEnMarcha(!enMarcha);
    }
  };
  const controles = useControlesDespiertos();
  const esToque = useRef(false);
  const recordarPuntero = (evento) => {
    esToque.current = evento.pointerType !== 'mouse';
  };
  const pulsarLaEscena = () => {
    const porToque = esToque.current && opciones.controles !== false;
    if (porToque) {
      controles.despertar(false);
    }
    // Con el dedo, el primer toque solo muestra los controles.
    if (!porToque || controles.despiertos) {
      if (opciones.alPulsarLaEscena !== undefined) {
        opciones.alPulsarLaEscena();
      } else if (!porToque) {
        alternar();
      }
    }
  };
  const alternarSonido = () => {
    setConSonido(!conSonido);
    if (opciones.alCambiarElSonido !== undefined) {
      opciones.alCambiarElSonido(!conSonido);
    }
  };
  let accion = {trazo: 'reproducir', rotulo: 'Reproducir'};
  if (termino) {
    accion = {trazo: 'repetir', rotulo: 'Volver a ver'};
  } else if (enMarcha) {
    accion = {trazo: 'pausar', rotulo: 'Pausar'};
  }
  let sonido = {trazo: 'sin_sonido', rotulo: 'Activar el sonido', visible: true};
  if (conSonido) {
    sonido = {trazo: 'con_sonido', rotulo: 'Silenciar'};
  }
  let clase = 'sintesis';
  if (!enMarcha) {
    clase = 'sintesis en-pausa';
  }
  if (controles.despiertos) {
    clase += ' con-controles';
  }
  return (
    <div class={clase} role="group" aria-label={`Síntesis: ${guion.volanta}, ${guion.titulo.join(' ')}`} {...gestosDeControles(controles)}>
      <div class="sintesis-marco" ref={marco} onPointerDown={recordarPuntero} onClick={pulsarLaEscena}>
        <div class="sintesis-lamina" style={{width: ANCHO, height: ALTO, transform: `scale(${escala})`}}>
          <ConVideo cuadro={cuadro} configuracion={{fps: FPS, width: ANCHO, height: ALTO, durationInFrames: total}}>
            <Sintesis guion={guion} escenas={escenas} conSubtitulos={opciones.subtitulos !== false} />
          </ConVideo>
        </div>
      </div>
      {opciones.controles !== false && (
        <>
          <div class="sintesis-accion">
            <Boton {...accion} alPulsar={alternar} />
          </div>
          <div class="sintesis-controles">
            <BarraDeEscenas escenas={escenas} cuadro={cuadro} irA={irA} enMarcha={enMarcha} reproducir={() => setEnMarcha(true)} />
            <div class="sintesis-botones">
              <Boton {...sonido} alPulsar={alternarSonido} />
            </div>
          </div>
        </>
      )}
    </div>
  );
};

/**
 * montar(elemento, guion, {musica, locucion, comenzar, sonido, controles, subtitulos, alMontar, alCambiarDeEscena, alCambiarElSonido, alTerminar,
 * alPulsarLaEscena}). Con «alPulsarLaEscena», el clic sobre la imagen la llama en lugar de pausar.
 * Reproduce el guion dentro del elemento. Volver a llamarla con otro guion reemplaza al anterior.
 * Con «locucion» (la que devuelve cargarLocucion o componerLocucion), los tiempos de cada escena son los de la voz.
 */
export const montar = async (elemento, guion, opciones = {}) => {
  await Promise.all([document.fonts.load("700 40px 'Open Sans Variable'"), document.fonts.load("400 40px 'Archivo Black'")]);
  let conTiempos = guion;
  if (opciones.locucion !== undefined) {
    conTiempos = {...guion, lineas: opciones.locucion.lineas};
  }
  render(null, elemento);
  render(<Reproductor guion={conTiempos} opciones={opciones} />, elemento);
};

export const desmontar = (elemento) => render(null, elemento);

// Cuadro de la portada con sus entradas ya terminadas.
const CUADRO_DE_PORTADA = 60;
const SEGUNDOS_DE_PORTADA = 4;

const DibujoDetenido = ({guion, cuadro}) => {
  const escenas = useMemo(() => tiemposDe(guion, FPS), [guion]);
  const [marco, escala] = useEscala();
  return (
    <div class="sintesis sintesis-portada" aria-hidden="true">
      <div class="sintesis-marco" ref={marco}>
        <div class="sintesis-lamina" style={{width: ANCHO, height: ALTO, transform: `scale(${escala})`}}>
          <ConVideo cuadro={cuadro} configuracion={{fps: FPS, width: ANCHO, height: ALTO, durationInFrames: totalDe(escenas)}}>
            <Sintesis guion={guion} escenas={escenas} conSubtitulos={false} />
          </ConVideo>
        </div>
      </div>
    </div>
  );
};

/** Dibuja la portada detenida, sin controles, sonido ni voz.
 *  «portada» trae id, lugar, volanta, titulo, portada, estilo, mapa y, si la hay, la escena de la portada. */
export const dibujarPortada = async (elemento, portada) => {
  await Promise.all([document.fonts.load("700 40px 'Open Sans Variable'"), document.fonts.load("400 40px 'Archivo Black'")]);
  const escenas = {};
  if (portada.escena) {
    escenas.portada = portada.escena;
  }
  const guion = {...portada, escenas, graficos: {}, lineas: [{escena: 'portada', texto: '', minimo: SEGUNDOS_DE_PORTADA}]};
  render(<DibujoDetenido guion={guion} cuadro={CUADRO_DE_PORTADA} />, elemento);
};

/** Dibuja detenido un cuadro de un guion completo, sin controles ni sonido. Lo usan las muestras de studio. */
export const dibujarCuadro = async (elemento, guion, cuadro) => {
  await Promise.all([document.fonts.load("700 40px 'Open Sans Variable'"), document.fonts.load("400 40px 'Archivo Black'")]);
  render(<DibujoDetenido guion={guion} cuadro={cuadro} />, elemento);
};
export {registrarEstaticos};
