/** Música y voz de una síntesis en un mismo contexto de audio. Mientras suena, marca el tiempo de la animación. */
const VOLUMEN_DE_LA_MUSICA = 0.45;
const VOLUMEN_DE_LA_MUSICA_BAJO_LA_VOZ = 0.17;

const SEGUNDOS_DE_TRANSICION = 0.4;

let contexto = null;

// El contexto se comparte entre síntesis: los navegadores admiten pocos y lo habilitan una vez, con un clic.
const obtenerContexto = () => {
  if (contexto === null) {
    contexto = new AudioContext();
  }
  return contexto;
};

export class Sonido {
  constructor(direccionDeLaMusica, locucion) {
    this.direccionDeLaMusica = direccionDeLaMusica;
    this.locucion = locucion;
    this.musica = null;
    this.ganancia = null;
    this.voz = null;
    this.pedido = false;
    this.origen = null;
  }

  preparar() {
    const {locucion} = this;
    this.ganancia = obtenerContexto().createGain();
    this.ganancia.connect(contexto.destination);
    if (this.direccionDeLaMusica !== undefined) {
      this.musica = new Audio(this.direccionDeLaMusica);
      this.musica.loop = true;
      contexto.createMediaElementSource(this.musica).connect(this.ganancia);
    }
    if (locucion !== undefined) {
      this.audioDeLaVoz = contexto.createBuffer(1, locucion.muestras.length, locucion.frecuencia);
      this.audioDeLaVoz.copyToChannel(locucion.muestras, 0);
    }
  }

  /** «segundoActual»: función que dice por dónde va la animación, porque el permiso del navegador puede tardar. */
  async iniciar(segundoActual) {
    if (this.ganancia === null) {
      this.preparar();
    }
    this.pedido = true;
    await contexto.resume();
    if (this.pedido) {
      this.sonarDesde(segundoActual());
      if (this.musica !== null) {
        await this.musica.play();
      }
    }
  }

  sonarDesde(segundo) {
    this.callarVoz();
    this.origen = contexto.currentTime - segundo;
    if (this.locucion !== undefined) {
      this.voz = contexto.createBufferSource();
      this.voz.buffer = this.audioDeLaVoz;
      this.voz.connect(contexto.destination);
      this.voz.start(0, segundo);
    }
  }

  callarVoz() {
    if (this.voz !== null) {
      this.voz.stop();
      this.voz.disconnect();
      this.voz = null;
    }
  }

  detener() {
    this.pedido = false;
    this.origen = null;
    this.callarVoz();
    if (this.musica !== null) {
      this.musica.pause();
    }
  }

  suena() {
    return this.origen !== null;
  }

  segundo() {
    return contexto.currentTime - this.origen;
  }

  /** De 0 a 1: cuánta voz hay en un momento. Sube antes de que empiece una oración y baja después de que termina. */
  presenciaDeVoz(segundo) {
    if (this.locucion === undefined) {
      return 0;
    }
    return this.locucion.momentosConVoz.reduce((mayor, {desde, hasta}) => {
      const distancia = Math.max(desde - segundo, segundo - hasta, 0);
      return Math.max(mayor, 1 - distancia / SEGUNDOS_DE_TRANSICION);
    }, 0);
  }

  /** «proporcion» va de 0 a 1 y sirve para el fundido del final. */
  ajustarMusica(proporcion, segundo) {
    if (this.ganancia !== null) {
      const baja = (VOLUMEN_DE_LA_MUSICA - VOLUMEN_DE_LA_MUSICA_BAJO_LA_VOZ) * this.presenciaDeVoz(segundo);
      this.ganancia.gain.value = (VOLUMEN_DE_LA_MUSICA - baja) * proporcion;
    }
  }

  cerrar() {
    this.detener();
    if (this.ganancia !== null) {
      this.ganancia.disconnect();
    }
  }
}
