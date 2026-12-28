import {desmontar, dibujarCuadro, dibujarPortada, montar, registrarEstaticos} from './reproductor';
import {cargarLocucion, componerLocucion, piezasDisponibles} from './locucion';
import estaticos from '../motor/estaticos';
import {configurarProyecto} from '../compartido/recursos/comunes/proyecto';

registrarEstaticos(estaticos);
window.SintesisDePoblaciones = {montar, desmontar, dibujarCuadro, dibujarPortada, configurar: configurarProyecto, componerLocucion, cargarLocucion, piezasDisponibles};
