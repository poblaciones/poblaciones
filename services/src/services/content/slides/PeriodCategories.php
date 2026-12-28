<?php

namespace helena\services\content\slides;

/** Categorías que son años o décadas consecutivos, como «Antes de 1940», «1940 a 1949», «2020». */
class PeriodCategories
{
	private const YEAR_PATTERN = '/\b(1[5-9]\d\d|20\d\d)\b/';
	private const OPEN_START_PATTERN = '/antes|anterior|hasta/iu';
	private const DECADE = 10;

	/** @return array[]|null Year, Value, Caption; ordenadas, o null si las categorías no son períodos. */
	public static function Parse(array $categories) : ?array
	{
		$periods = [];
		foreach ($categories as $category)
		{
			if (preg_match(self::YEAR_PATTERN, $category['Caption'], $matches) !== 1)
				return null;
			$year = intval($matches[1]);
			if (preg_match(self::OPEN_START_PATTERN, $category['Caption']) === 1)
				$year--;
			$periods[] = ['Year' => $year, 'Value' => $category['Value'], 'Caption' => $category['Caption'],
				'IsOpenStart' => preg_match(self::OPEN_START_PATTERN, $category['Caption']) === 1];
		}
		usort($periods, fn($a, $b) => $a['Year'] <=> $b['Year']);
		if (count($periods) < 3 || self::Step($periods) === null)
			return null;
		return $periods;
	}

	/** El paso entre períodos (1 o 10 años), sin contar el primero si es abierto. */
	public static function Step(array $periods) : ?int
	{
		$first = 1;
		if ($periods[0]['IsOpenStart'])
			$first = 2;
		$step = null;
		for ($index = $first; $index < count($periods); $index++)
		{
			$difference = $periods[$index]['Year'] - $periods[$index - 1]['Year'];
			if ($step === null)
				$step = $difference;
			if ($difference !== $step || ($step !== 1 && $step !== self::DECADE))
				return null;
		}
		return $step;
	}

	/** Regla G: la última década está incompleta si no terminó al momento de la edición. */
	public static function IsLastIncomplete(array $periods, string $edition) : bool
	{
		$last = $periods[count($periods) - 1];
		if (self::Step($periods) !== self::DECADE || preg_match(self::YEAR_PATTERN, $edition, $matches) !== 1)
			return false;
		return $last['Year'] + self::DECADE - 1 > intval($matches[1]);
	}

	/** El año del período más reciente desde el cual se acumula más de la mitad de los registros. */
	public static function MajoritySince(array $periods) : array
	{
		$total = SlideRules::Total($periods);
		$accumulated = 0;
		for ($index = count($periods) - 1; $index >= 0; $index--)
		{
			$accumulated += $periods[$index]['Value'];
			if ($accumulated * 2 > $total)
				return ['Year' => $periods[$index]['Year'], 'Amount' => $accumulated, 'Total' => $total];
		}
		return ['Year' => $periods[0]['Year'], 'Amount' => $total, 'Total' => $total];
	}
}
