// Única definición de los tiempos: la usan la composición, el editor y las herramientas.
// Con audio, cada línea trae su inicio y su fin; sin audio (editor y pruebas) la duración se estima.
// El video queda en pausa en su último cuadro: ahí no debe verse el subtítulo.
const SEGUNDOS_FINALES_SIN_SUBTITULO = 0.1;

const estimar = (linea, ritmo, cuadrosPorSegundo) => {
  const textoLeido = linea.fonetica || linea.texto;
  const hablado = textoLeido.split(/\s+/).length / ritmo.palabras_por_segundo;
  const segundos = Math.max(hablado, linea.minimo) + (linea.pausa || 0);
  return {
    cuadros: Math.ceil(segundos * cuadrosPorSegundo),
    cuadrosHablados: Math.ceil(hablado * cuadrosPorSegundo),
  };
};

export const duracionDeLinea = (linea, ritmo, cuadrosPorSegundo, desde) => {
  if (linea.fin === undefined) {
    return estimar(linea, ritmo, cuadrosPorSegundo);
  }
  const cuadros = Math.round(linea.fin * cuadrosPorSegundo) - desde;
  return {cuadros, cuadrosHablados: cuadros};
};

export const calcularTiempos = (lineas, ritmo, cuadrosPorSegundo) => {
  let desde = 0;
  return lineas.map((linea, posicion) => {
    const duracion = duracionDeLinea(linea, ritmo, cuadrosPorSegundo, desde);
    let cuadrosConSubtitulo = duracion.cuadros;
    if (posicion === lineas.length - 1) {
      cuadrosConSubtitulo -= Math.ceil(SEGUNDOS_FINALES_SIN_SUBTITULO * cuadrosPorSegundo);
    }
    const conTiempos = {...linea, ...duracion, cuadrosConSubtitulo, desde};
    desde += duracion.cuadros;
    return conTiempos;
  });
};
