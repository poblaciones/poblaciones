<?php

namespace helena\services\content\slides;

/** Dibujo de una cantidad: figuras repetidas o, si es grande y hay regiones, círculos por región. */
class FigureScale
{
	private const MAX_FIGURES = 40;
	private const BUBBLES_FROM = 10000;

	public static function Drawing(IndicatorFacts $facts) : array
	{
		$regions = self::RegionsWithValue($facts);
		if ($facts->Value >= self::BUBBLES_FROM && count($regions) > 1)
			return ['Kind' => 'bubbles', 'Rows' => $regions];
		$unit = self::UnitFor($facts->Value);
		return ['Kind' => 'repeated', 'Unit' => $unit, 'Count' => intval(ceil($facts->Value / $unit))];
	}

	public static function Legend(array $drawing, string $unitPlural) : string
	{
		if ($drawing['Kind'] === 'bubbles')
			return 'El tamaño de cada círculo indica la cantidad en cada jurisdicción.';
		if ($drawing['Unit'] > 1)
			return 'Cada figura representa ' . SlidePhrases::Number($drawing['Unit']) . ' ' . $unitPlural . '.';
		return '';
	}

	/** El menor valor de la serie 1, 2, 5, 10, 20… con que las figuras no superan el máximo. */
	public static function UnitFor(float $value) : int
	{
		$magnitude = 1;
		while (true)
		{
			foreach ([1, 2, 5] as $step)
			{
				if ($value / ($magnitude * $step) <= self::MAX_FIGURES)
					return $magnitude * $step;
			}
			$magnitude *= 10;
		}
	}

	private static function RegionsWithValue(IndicatorFacts $facts) : array
	{
		$rows = [];
		foreach ($facts->Regions as $region)
		{
			if ($region['Value'] !== null && $region['Value'] > 0)
				$rows[] = ['Id' => $region['Id'], 'Caption' => $region['Caption'], 'Value' => $region['Value']];
		}
		return $rows;
	}
}
