import VueRouter from 'vue-router';
import { describe, it, expect } from './_harness.mjs';
import routes from '../router/routes.js';

const router = new VueRouter({ mode: 'abstract', base: '/content', routes });

function pageOf(address) {
	return router.resolve(address).route.matched[0];
}

function nameOf(address) {
	return router.resolve(address).route.name;
}

describe('Rutas del sitio público');

it('cada dirección abre su página', () => {
	const expected = {
		'/': 'home',
		'/cartografia/352001': 'work',
		'/delimitacion/101': 'boundary',
		'/lugar/79082': 'place',
		'/lugar/79082/2010': 'place',
		'/lugar/79082/2010/salud': 'place',
		'/lugares/municipios/5/2010': 'placeList',
		'/video/como-subir-datos': 'video',
		'/tema/salud': 'topic',
		'/explorar/type:casos': 'collection',
		'/autor/juan-perez': 'author',
		'/institucion/conicet': 'institution',
		'/buscar?q=tandil': 'search',
		'/catalogo': 'catalog',
		'/catalogo/delimitaciones': 'catalog',
		'/novedades': 'news',
		'/novedades/version-nueva': 'news',
		'/terminos': 'textPage'
	};
	Object.keys(expected).forEach(function (address) {
		expect(address + ' ' + nameOf(address)).toBe(address + ' ' + expected[address]);
	});
});

it('lo que no existe va a la página de no encontrado', () => {
	['/cartografia/abc', '/cartografia/1/2', '/no/existe', '/Terminos'].forEach(function (address) {
		expect(address + ' ' + nameOf(address)).toBe(address + ' notFound');
	});
});

it('todas las páginas tienen título', () => {
	['/', '/catalogo', '/terminos', '/no/existe'].forEach(function (address) {
		expect(Boolean(pageOf(address).meta.title)).toBe(true);
	});
});
