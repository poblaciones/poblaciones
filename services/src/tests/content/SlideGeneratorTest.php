<?php

namespace helena\tests\content;

use helena\services\content\slides\IndicatorFacts;
use helena\services\content\slides\SlideGenerator;
use helena\services\content\slides\SlidePhrases;
use helena\services\content\slides\SlideRecipe;
use PHPUnit\Framework\TestCase;

/** Los casos son láminas del prototipo; las cifras son las que se consultaron para hacerlo. */
class SlideGeneratorTest extends TestCase
{
	private function Facts(array $values, ?array $text = null) : IndicatorFacts
	{
		$facts = new IndicatorFacts();
		$facts->MetricId = 100;
		$facts->MetricName = 'Indicador';
		$facts->Edition = '2023';
		foreach ($values as $property => $value)
			$facts->$property = $value;
		if ($text !== null)
			$facts->Text = array_merge(['cvx_unit_singular' => '', 'cvx_unit_plural' => '', 'cvx_predicate_singular' => '',
				'cvx_predicate_plural' => '', 'cvx_scope' => '', 'cvx_count_is_informative' => 1, 'cvx_is_weighted' => 0,
				'cvx_grouping_labels' => null], $text);
		return $facts;
	}

	private function Category(string $caption, float $value) : array
	{
		return ['Caption' => $caption, 'Color' => '336699', 'Value' => $value, 'Records' => intval($value)];
	}

	private function TypesOf(array $recipes) : array
	{
		$types = [];
		foreach ($recipes as $recipe)
			$types[] = $recipe->Type;
		return $types;
	}

	public function testLenguasSeNombranYNoSeCuentanZonas() : void
	{
		$categories = [];
		for ($index = 1; $index <= 18; $index++)
			$categories[] = $this->Category("Lengua $index", $index);
		$facts = $this->Facts(['DatasetType' => 'S', 'IsCategorical' => true, 'Categories' => $categories, 'Value' => 171, 'Records' => 171],
			['cvx_unit_plural' => 'lenguas indígenas', 'cvx_count_is_informative' => 0]);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertContains(SlideRecipe::TYPE_NAMES, $this->TypesOf($recipes));
		$this->assertNotContains(SlideRecipe::TYPE_AMOUNT, $this->TypesOf($recipes));
		$this->assertSame('El mapa reúne 18 lenguas indígenas', $recipes[0]->Text());
	}

	public function testHogaresInquilinosSonUnoDeCadaCinco() : void
	{
		$facts = $this->Facts(['IsNormalized' => true, 'Value' => 3341956, 'Base' => 15932302],
			['cvx_unit_plural' => 'hogares', 'cvx_predicate_singular' => 'alquila su vivienda']);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertSame('1 de cada 5 hogares alquila su vivienda', $recipes[0]->Text());
		$this->assertSame('3.341.956 hogares sobre 15.932.302.', $recipes[0]->Detail);
	}

	public function testUnaCantidadPonderadaNoSeEscribeComoPersonas() : void
	{
		$facts = $this->Facts(['IsNormalized' => true, 'Value' => 7337.4, 'Base' => 73374.24],
			['cvx_unit_plural' => 'alumnos', 'cvx_predicate_singular' => 'repitió', 'cvx_is_weighted' => 1]);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertSame('1 de cada 10 alumnos repitió', $recipes[0]->Text());
		$this->assertStringNotContainsString('73.374', $recipes[0]->Detail);
		$this->assertNotContains(SlideRecipe::TYPE_AMOUNT, $this->TypesOf($recipes));
	}

	public function testBarriosPorDecadaMarcaLaIncompletaYNoProponeCambio() : void
	{
		$categories = [];
		foreach ([1900 => 13, 1910 => 39, 1920 => 34, 1930 => 54, 1940 => 95, 1950 => 191, 1960 => 361, 1970 => 472,
			1980 => 790, 1990 => 995, 2000 => 1735, 2010 => 1604, 2020 => 84] as $decade => $count)
			$categories[] = $this->Category("Década de $decade", $count);
		$facts = $this->Facts(['DatasetType' => 'S', 'IsCategorical' => true, 'Categories' => $categories, 'Value' => 6467,
			'Records' => 6467, 'Previous' => ['Edition' => '2022', 'Value' => 5687, 'Records' => 5687, 'IsComparable' => true]],
			['cvx_unit_plural' => 'barrios populares', 'cvx_predicate_singular' => 'se formó']);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertSame('El 53 % de los barrios populares se formó desde 2000', $recipes[0]->Text());
		$this->assertTrue($recipes[0]->Drawing['IsLastIncomplete']);
		$this->assertNotContains(SlideRecipe::TYPE_CHANGE, $this->TypesOf($recipes));
	}

	public function testFranjasDeDistintaDuracionSeComparanPorHora() : void
	{
		$facts = $this->Facts(['DatasetType' => 'S', 'VariableName' => 'Viajes de 6 a 12 h', 'Value' => 3945011,
			'Edition' => '2021', 'Siblings' => [['Name' => 'Viajes de 12 a 17 h', 'Value' => 3680078],
				['Name' => 'Viajes de 17 a 24 h', 'Value' => 3102433]]],
			['cvx_unit_plural' => 'viajes', 'cvx_scope' => 'en colectivo con SUBE', 'cvx_count_is_informative' => 0]);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertSame('En 2021 hubo 10.727.522 viajes en colectivo con SUBE', $recipes[0]->Text());
		$heights = [];
		foreach ($recipes[0]->Drawing['Bands'] as $band)
			$heights[] = $band['Height'];
		$this->assertSame(max($heights), $heights[1]);
	}

	public function testUnaCategoriaDominanteSeDescarta() : void
	{
		$facts = $this->Facts(['IsCategorical' => true, 'Categories' => [$this->Category('Sí', 97), $this->Category('No', 3)]],
			['cvx_unit_plural' => 'barrios']);

		$this->assertSame([], (new SlideGenerator('Argentina'))->ForMetric([$facts]));
	}

	public function testSinTextoConfirmadoSoloQuedaLaPregunta() : void
	{
		$facts = $this->Facts(['IsNormalized' => true, 'Value' => 20, 'Base' => 100, 'MetricName' => 'Hogares inquilinos',
			'Regions' => [['Id' => 1, 'Caption' => 'A', 'Value' => null, 'Base' => null]]]);

		$recipes = (new SlideGenerator('Argentina'))->ForMetric([$facts]);

		$this->assertSame(['question'], $this->TypesOf($recipes));
		$this->assertNull($recipes[0]->Drawing['Rows'][0]['Value']);
	}

	public function testElRedondeoSeAdmiteHastaUnCincoPorCiento() : void
	{
		$this->assertSame([4, 10], SlidePhrases::OneIn(19216 / 45653));
		$this->assertNull(SlidePhrases::OneIn(0.36));
	}

	public function testLaHuellaNoCambiaConLasCifras() : void
	{
		$text = ['cvx_unit_plural' => 'hogares', 'cvx_predicate_singular' => 'alquila'];
		$generator = new SlideGenerator('Argentina');
		$first = $generator->ForMetric([$this->Facts(['IsNormalized' => true, 'Value' => 20, 'Base' => 100], $text)]);
		$corrected = $generator->ForMetric([$this->Facts(['IsNormalized' => true, 'Value' => 26, 'Base' => 100], $text)]);

		$this->assertSame($first[0]->Hash(), $corrected[0]->Hash());
	}
}
