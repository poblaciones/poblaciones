<?php

namespace helena\services\content\slides;

/** Variables iguales salvo por la franja horaria o de edad. */
class BandVariables
{
	private const BAND_PATTERN = '/(\d{1,2})\s*(?:a|-|–)\s*(\d{1,3})\s*(años|horas|hs|h)?\b/iu';
	private const MIN_BANDS = 3;

	/** @return array[]|null Caption, Value, Height (lo que se compara) y Hours, o null si no forman franjas. */
	public static function Find(IndicatorFacts $facts) : ?array
	{
		$own = self::Split($facts->VariableName);
		if ($own === null)
			return null;
		$variables = array_merge([['Name' => $facts->VariableName, 'Value' => $facts->Value]], $facts->Siblings);
		$bands = [];
		foreach ($variables as $variable)
		{
			$parts = self::Split($variable['Name']);
			if ($parts !== null && $parts['Stem'] === $own['Stem'])
				$bands[] = self::Band($parts, $variable['Value']);
		}
		if (count($bands) < self::MIN_BANDS)
			return null;
		usort($bands, fn($a, $b) => $a['From'] <=> $b['From']);
		return $bands;
	}

	private static function Split(string $name) : ?array
	{
		if (preg_match(self::BAND_PATTERN, $name, $matches) !== 1)
			return null;
		$unit = 'h';
		if (isset($matches[3]) && mb_strtolower($matches[3]) === 'años')
			$unit = 'años';
		return ['Stem' => mb_strtolower(trim(preg_replace(self::BAND_PATTERN, '#', $name))) . '|' . $unit,
			'From' => intval($matches[1]), 'To' => intval($matches[2]), 'Unit' => $unit, 'Caption' => trim($matches[0])];
	}

	/** Regla H: las franjas horarias de distinta duración se comparan por hora. */
	private static function Band(array $parts, float $value) : array
	{
		$hours = null;
		$height = $value;
		if ($parts['Unit'] === 'h')
		{
			$hours = $parts['To'] - $parts['From'];
			if ($hours <= 0)
				$hours += 24;
			$height = $value / $hours;
		}
		return ['From' => $parts['From'], 'Caption' => $parts['Caption'], 'Value' => $value, 'Height' => $height, 'Hours' => $hours];
	}
}
