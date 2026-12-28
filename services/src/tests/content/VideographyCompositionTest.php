<?php

namespace helena\tests\content;

use helena\services\content\videographies\Choices;
use helena\services\content\videographies\Language;
use helena\services\content\videographies\Randomness;
use InvalidArgumentException;
use PHPUnit\Framework\TestCase;

class VideographyCompositionTest extends TestCase
{
	public function testLaMismaSemillaRepiteLosSorteos() : void
	{
		$primero = new Randomness('1002-salud');
		$segundo = new Randomness('1002-salud');
		for ($i = 0; $i < 5; $i++)
			$this->assertSame($primero->Fraccion(), $segundo->Fraccion());
	}

	public function testSeConservaLoElegidoMientrasSigaSiendoValido() : void
	{
		$choices = new Choices(new Randomness('semilla'), ['color' => 'selva']);
		$this->assertSame('selva', $choices->Elegir('color', ['petroleo', 'selva', 'noche']));
		$this->assertSame(['color' => 'selva'], $choices->Hechas());
	}

	public function testUnaEleccionQueDejoDeExistirSeSorteaDeNuevo() : void
	{
		$choices = new Choices(new Randomness('semilla'), ['color' => 'retirado']);
		$this->assertContains($choices->Elegir('color', ['petroleo', 'noche']), ['petroleo', 'noche']);
	}

	public function testLasProporcionesConcuerdanConLaUnidad() : void
	{
		$this->assertSame(['uno de cada cuatro hogares', 'singular'], Language::Proporcion(25.0, 'hogares'));
		$this->assertSame(['una de cada cuatro personas', 'singular'], Language::Proporcion(25.0, 'personas'));
		$this->assertSame(['casi todos los hogares', 'plural'], Language::Proporcion(99.0, 'hogares'));
	}

	public function testUnPorcentajeFueraDeRangoInterrumpe() : void
	{
		$this->expectException(InvalidArgumentException::class);
		Language::Proporcion(101.0, 'hogares');
	}
}
