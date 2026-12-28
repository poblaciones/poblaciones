<?php

namespace helena\services\content;

use helena\classes\App;

/** El texto buscado, separado en las palabras que nombran un lugar y las que nombran un dato. */
class SearchQuery
{
	private const CONNECTORS = ['a', 'al', 'con', 'de', 'del', 'e', 'el', 'en', 'la', 'las', 'los', 'o', 'por', 'sin', 'y'];
	// Palabras más cortas coinciden solo completas.
	private const PREFIX_LENGTH = 4;

	public string $Normalized;
	public array $Words = [];

	/** @param array $levelWords nombres de nivel («barrio», «partido»), que no cuentan */
	public function __construct(string $text, array $levelWords)
	{
		$text = ' ' . mb_strtolower(trim($text)) . ' ';
		foreach (App::Settings()->Map()->Autocomplete as $from => $to)
			$text = str_replace(' ' . mb_strtolower($from) . ' ', ' ' . $to . ' ', $text);
		$this->Normalized = self::Normalize($text);

		$ignored = self::CONNECTORS;
		foreach ($levelWords as $caption)
			$ignored[] = self::Normalize($caption);
		foreach (explode(' ', $this->Normalized) as $word)
		{
			if ($word !== '' && !in_array($word, $ignored, true))
				$this->Words[] = $word;
		}
	}

	public static function Normalize(string $text) : string
	{
		return str_replace('-', ' ', Slug::FromCaption($text));
	}

	/** Si la palabra buscada corresponde a alguna palabra del texto. */
	public static function Matches(string $word, string $text) : bool
	{
		foreach (explode(' ', self::Normalize($text)) as $candidate)
		{
			if ($candidate === $word || (strlen($word) >= self::PREFIX_LENGTH && str_starts_with($candidate, $word)))
				return true;
		}
		return false;
	}
}
