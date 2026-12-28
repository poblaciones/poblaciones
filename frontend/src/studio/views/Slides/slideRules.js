// Por qué el generador propone cada tipo de lámina, en lenguaje corriente.
export const SLIDE_TYPES = {
	question: { caption: 'Pregunta', rule: 'Porcentaje o tasa en áreas que se pueden mostrar en el mapa.' },
	amount: { caption: 'Cantidad', rule: 'Suma de personas, hogares u objetos, o registros que se pueden contar.' },
	share: { caption: 'Proporción', rule: '«1 de cada N» si el redondeo se aparta hasta un 5 %; si no, el porcentaje.' },
	periods: { caption: 'Períodos', rule: 'Años o décadas consecutivos: desde cuándo se acumula más de la mitad.' },
	names: { caption: 'Nombres', rule: 'Entre 8 y 25 categorías con nombre propio cuyo recuento no informa.' },
	bands: { caption: 'Franjas', rule: 'Variables iguales salvo por el horario o la edad.' },
	change: { caption: 'Cambio', rule: 'Ediciones comparables con la misma forma de relevar.' },
	territory: { caption: 'Territorio', rule: 'Más de 500 ubicaciones en una misma ciudad.' },
	presentation: { caption: 'Presentación', rule: 'Título y resumen de una cartografía o delimitación.' },
	manual: { caption: 'A mano', rule: 'Escrita por una persona.' }
};
