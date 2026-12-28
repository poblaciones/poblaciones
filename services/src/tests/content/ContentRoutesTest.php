<?php

namespace helena\tests\content;

use helena\services\content\ContentRoutes;
use PHPUnit\Framework\TestCase;

class ContentRoutesTest extends TestCase
{
	public static function existingPaths() : array
	{
		return [
			['', 'home'],
			['cartografia/352001', 'work'],
			['delimitacion/101', 'boundary'],
			['lugar/79082', 'place'],
			['lugar/79082/2010', 'place'],
			['lugar/79082/salud', 'place'],
			['lugar/79082/2010/salud', 'place'],
			['lugares/municipios/5', 'placeList'],
			['lugares/municipios/5/2010', 'placeList'],
			['video/como-subir-datos', 'video'],
			['tema/salud', 'topic'],
			['explorar/recent', 'collection'],
			['explorar/type:casos', 'collection'],
			['autor/juan-perez', 'author'],
			['institucion/conicet', 'institution'],
			['buscar', 'search'],
			['catalogo', 'catalog'],
			['catalogo/delimitaciones', 'catalog'],
			['linea-de-tiempo', 'timeline'],
			['como-se-usa', 'textPage'],
			['hacer-mapas', 'textPage'],
			['novedades', 'news'],
			['novedades/version-nueva', 'news'],
			['institucional', 'institutional'],
			['contacto', 'contact'],
			['suscribirse', 'subscribe'],
			['vista-previa', 'preview'],
			['terminos', 'textPage']
		];
	}

	/**
	 * @dataProvider existingPaths
	 */
	public function testReconoceLasDireccionesDelSitio(string $path, string $page) : void
	{
		$this->assertSame($page, ContentRoutes::Resolve($path));
	}

	public static function missingPaths() : array
	{
		return [
			['cartografia/abc'],
			['cartografia/1/2'],
			['no/existe'],
			['Terminos'],
			['lugar/1/2010/salud/otro'],
			["terminos\n"]
		];
	}

	/**
	 * @dataProvider missingPaths
	 */
	public function testRechazaLasDireccionesInexistentes(string $path) : void
	{
		$this->assertNull(ContentRoutes::Resolve($path));
	}

	public function testCanonicalPathDropsTheYearOfAPlace() : void
	{
		$this->assertSame('lugar/12/poblacion', ContentRoutes::GetCanonicalPath('place', 'lugar/12/2010/poblacion'));
		$this->assertSame('lugares/departamentos/12', ContentRoutes::GetCanonicalPath('placeList', 'lugares/departamentos/12/2010'));
		$this->assertSame('video/demo', ContentRoutes::GetCanonicalPath('video', 'video/demo'));
	}

	public function testLaDireccionRelativaNoIncluyeLaBase() : void
	{
		$this->assertSame('', ContentRoutes::GetRelativePath('/content', '/content'));
		$this->assertSame('lugar/1', ContentRoutes::GetRelativePath('/content/lugar/1', '/content'));
	}
}
