/** Identidad del proyecto (nombre, marca, colores y contacto): se suma a los valores comunes de tokens.json. */
import identidad from '../../identidad/identidad.json';
import tokens from '../identidad/tokens.json';

const CAMPOS_OBLIGATORIOS = ['nombre', 'home', 'marca', 'colores'];
const COLORES_OBLIGATORIOS = ['principal', 'oscuro', 'acento'];

const verificarIdentidad = (datos) => {
  CAMPOS_OBLIGATORIOS.forEach((campo) => {
    if (!(campo in datos)) {
      throw new Error(`Falta «${campo}» en producciones/videos/identidad/identidad.json`);
    }
  });
  COLORES_OBLIGATORIOS.forEach((color) => {
    if (!(color in datos.colores)) {
      throw new Error(`Falta el color «${color}» en producciones/videos/identidad/identidad.json`);
    }
  });
};

verificarIdentidad(identidad);

// Sin degradados propios, se derivan de los colores del proyecto.
const degradadosDelProyecto = () => {
  const derivados = {
    fondo_evento: [identidad.colores.oscuro, identidad.colores.oscuro],
    tarjeta: [identidad.colores.principal, identidad.colores.oscuro],
  };
  return {...derivados, ...(identidad.degradados || {})};
};

export const proyecto = identidad;
// Nombres anteriores de los colores de Poblaciones, para las escenas de videos ya hechos que todavía los usan.
const NOMBRES_HEREDADOS = {petroleo: 'oscuro', celeste: 'principal', celeste_poblaciones: 'acento'};

const coloresConNombresHeredados = () => {
  const resultado = {...tokens.colores, ...identidad.colores};
  Object.entries(NOMBRES_HEREDADOS).forEach(([heredado, actual]) => {
    resultado[heredado] = identidad.colores[actual];
  });
  return resultado;
};

export const colores = coloresConNombresHeredados();
export const degradados = {...(tokens.degradados || {}), ...degradadosDelProyecto()};

export let redes = identidad.redes || [];
export let tieneRedes = redes.length > 0;
export let contacto = identidad.contacto || '';
export const conector = identidad.conector || null;

const logosInstitucionales = identidad.logos_institucionales || {};
export const logosALaIzquierda = logosInstitucionales.izquierda || [];
export const logosALaDerecha = logosInstitucionales.derecha || [];
export const todosLosLogosInstitucionales = [...logosALaIzquierda, ...logosALaDerecha];
export const logosEnLaOla = identidad.logos_en_la_ola || [];
export const puntosArgentinaEnElCierre = identidad.puntos_argentina_en_el_cierre === true;

// La dirección se muestra completa, con https:// (recursos/identidad/CATALOGO.md).
export let direccion = identidad.home;

/** Datos del sitio que reemplazan a los de identidad.json: {direccion, contacto, redes}. */
export const configurarProyecto = (datos) => {
  if (datos.direccion) {
    direccion = datos.direccion;
  }
  if (datos.contacto) {
    contacto = datos.contacto;
  }
  if (datos.redes) {
    redes = datos.redes;
    tieneRedes = redes.length > 0;
  }
};
