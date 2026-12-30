<?php

namespace helena\tests\content;

use helena\services\content\calculation\CalculationStatus;
use helena\services\content\calculation\PlaceCalculation;
use helena\services\content\calculation\PlaceRegistry;
use PHPUnit\Framework\TestCase;

class CalculationStatusTest extends TestCase
{
	public function testCuentaLugaresNuevosRetiradosYModificados() : void
	{
		$expected = [1 => ['LevelId' => 1, 'Caption' => 'Uno'], 2 => ['LevelId' => 1, 'Caption' => 'Dos nuevo'],
			3 => ['LevelId' => 1, 'Caption' => 'Tres']];
		$registered = [['ItemId' => '1', 'LevelId' => '1', 'Caption' => 'Uno'], ['ItemId' => '2', 'LevelId' => '1', 'Caption' => 'Dos'],
			['ItemId' => '9', 'LevelId' => '1', 'Caption' => 'Nueve']];

		$this->assertSame(['New' => 1, 'Removed' => 1, 'Changed' => 1], PlaceRegistry::Compare($expected, $registered));
	}

	public function testQuedanPendientesLasModificadasYLasNuncaCalculadas() : void
	{
		$sources = [['VersionId' => '501'], ['VersionId' => '601'], ['VersionId' => '701']];

		$this->assertSame([['VersionId' => '601'], ['VersionId' => '701']], PlaceCalculation::PendingSources($sources, ['501']));
	}

	public function testRecomiendaSegunLoDesactualizado() : void
	{
		$sinCambios = ['New' => 0, 'Removed' => 0, 'Changed' => 0];
		$conNuevos = ['New' => 2, 'Removed' => 0, 'Changed' => 0];

		$this->assertNull(CalculationStatus::RecommendedMode($sinCambios, false, 0));
		$this->assertSame(PlaceCalculation::MODE_PENDING, CalculationStatus::RecommendedMode($sinCambios, false, 3));
		$this->assertSame(PlaceCalculation::MODE_ALL, CalculationStatus::RecommendedMode($conNuevos, false, 3));
		$this->assertSame(PlaceCalculation::MODE_ALL, CalculationStatus::RecommendedMode($sinCambios, true, 0));
	}
}
