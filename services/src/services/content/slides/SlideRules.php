<?php

namespace helena\services\content\slides;

/** Reglas de descarte: cada una evita una lámina incorrecta surgida de un caso real. */
class SlideRules
{
	private const SINGLE_CATEGORY_LIMIT = 0.95;

	/** Regla D: con nombres repetidos no se pueden ordenar las categorías. */
	public static function HasRepeatedCaptions(array $categories) : bool
	{
		$captions = [];
		foreach ($categories as $category)
			$captions[] = mb_strtolower(trim($category['Caption']));
		return count($captions) !== count(array_unique($captions));
	}

	/** Regla C: las categorías que agrupan a otras no encabezan ni suman al total. */
	public static function WithoutGrouping(array $categories, array $groupingLabels) : array
	{
		$ret = [];
		foreach ($categories as $category)
		{
			if (!in_array($category['Caption'], $groupingLabels, true))
				$ret[] = $category;
		}
		return $ret;
	}

	public static function Total(array $categories) : float
	{
		$total = 0;
		foreach ($categories as $category)
			$total += $category['Value'];
		return $total;
	}

	public static function Largest(array $categories) : ?array
	{
		$largest = null;
		foreach ($categories as $category)
		{
			if ($largest === null || $category['Value'] > $largest['Value'])
				$largest = $category;
		}
		return $largest;
	}

	/** Regla J. */
	public static function HasDominantCategory(array $categories) : bool
	{
		$total = self::Total($categories);
		if ($total <= 0)
			return true;
		return self::Largest($categories)['Value'] / $total > self::SINGLE_CATEGORY_LIMIT;
	}

	/** Regla F: en ubicaciones y zonas, un cambio en la cantidad de registros puede deberse al
	 *  relevamiento y no a lo medido. */
	public static function IsRegistryGrowth(IndicatorFacts $facts) : bool
	{
		return $facts->DatasetType !== IndicatorFacts::DATASET_AREAS && $facts->Previous !== null
			&& $facts->Previous['Records'] !== $facts->Records;
	}
}
