<?php

namespace helena\services\content\slides;

/** Formatos y giros en castellano que usan las láminas. */
class SlidePhrases
{
	public const MAX_PHRASE_LENGTH = 90;
	private const ROUNDING_TOLERANCE = 0.05;
	private const MAX_ONE_IN = 10;
	private const FEMININE_ENDINGS = ['as', 'ciones', 'siones', 'dades', 'redes'];

	public static function Number(float $value, int $decimals = 0) : string
	{
		return number_format($value, $decimals, ',', '.');
	}

	public static function Percent(float $ratio) : string
	{
		$percent = $ratio * 100;
		$decimals = 0;
		if ($percent < 10)
			$decimals = 1;
		return self::Number($percent, $decimals);
	}

	/**
	 * «1 de cada N», o «k de cada 10», solo si el redondeo se aparta hasta un 5 % del valor.
	 * @return array|null [k, N], o null si corresponde escribir el porcentaje.
	 */
	public static function OneIn(float $ratio) : ?array
	{
		if ($ratio <= 0 || $ratio >= 1)
			return null;
		$n = intval(round(1 / $ratio));
		if ($n >= 2 && $n <= self::MAX_ONE_IN && self::IsCloseTo(1 / $n, $ratio))
			return [1, $n];
		$tenths = intval(round($ratio * 10));
		if ($tenths >= 1 && $tenths <= 9 && self::IsCloseTo($tenths / 10, $ratio))
			return [$tenths, 10];
		return null;
	}

	private static function IsCloseTo(float $rounded, float $exact) : bool
	{
		return abs($rounded - $exact) / $exact <= self::ROUNDING_TOLERANCE;
	}

	/** El artículo se deduce de la terminación; la frase se revisa antes de aprobarse. */
	public static function Article(string $plural) : string
	{
		$words = explode(' ', trim($plural));
		$first = mb_strtolower($words[0]);
		foreach (self::FEMININE_ENDINGS as $ending)
		{
			if (str_ends_with($first, $ending))
				return 'las';
		}
		return 'los';
	}

	public static function Lowercase(string $caption) : string
	{
		$first = mb_substr($caption, 0, 1);
		$second = mb_substr($caption, 1, 1);
		// Las siglas se conservan.
		if ($second !== '' && $second === mb_strtoupper($second) && $second !== mb_strtolower($second))
			return $caption;
		return mb_strtolower($first) . mb_substr($caption, 1);
	}

	/** Reemplaza cada {clave} por su valor y limpia los espacios que dejan las claves vacías. */
	public static function Fill(string $template, array $slots) : string
	{
		$pairs = [];
		foreach ($slots as $key => $value)
			$pairs['{' . $key . '}'] = $value;
		$text = strtr($template, $pairs);
		$text = preg_replace('/\s+/u', ' ', $text);
		return trim(str_replace([' .', ' ,'], ['.', ','], $text));
	}
}
