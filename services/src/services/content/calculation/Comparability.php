<?php

namespace helena\services\content\calculation;

/** Si cada edición de un lugar se puede comparar con la más reciente. No accede a la base. */
class Comparability
{
	/**
	 * @param array $editions De la más reciente a la más antigua: Date (AAAA-MM-DD), Area y Population.
	 * @return array Un booleano por edición. La primera que no cumple corta: las anteriores tampoco son comparables.
	 */
	public static function Flags(array $editions, array $areaRange, array $growthRange) : array
	{
		$flags = [];
		$isComparable = true;
		foreach ($editions as $position => $edition)
		{
			if ($position > 0 && $isComparable)
				$isComparable = self::IsAreaSimilar($edition, $editions[0], $areaRange)
					&& self::IsGrowthPlausible($edition, $editions[$position - 1], $growthRange);
			$flags[] = $isComparable;
		}
		return $flags;
	}

	private static function IsAreaSimilar(array $edition, array $latest, array $range) : bool
	{
		if (!$latest['Area'] || !$edition['Area'])
			return true;
		$ratio = $edition['Area'] / $latest['Area'];
		return $ratio >= $range[0] && $ratio <= $range[1];
	}

	private static function IsGrowthPlausible(array $edition, array $next, array $range) : bool
	{
		if (!$edition['Population'] || !$next['Population'])
			return true;
		$years = (strtotime($next['Date']) - strtotime($edition['Date'])) / (365.25 * 86400);
		if ($years <= 0)
			return true;
		$annualGrowth = pow($next['Population'] / $edition['Population'], 1 / $years) - 1;
		return $annualGrowth >= $range[0] && $annualGrowth <= $range[1];
	}
}
