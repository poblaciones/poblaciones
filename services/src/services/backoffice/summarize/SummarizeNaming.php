<?php

namespace helena\services\backoffice\summarize;

use minga\framework\ErrorException;

class SummarizeNaming
{
	const MAX_CAPTION_LENGTH = 100;
	const DUPLICATE_SUFFIX_RESERVE = 6;
	const CONNECTORS = ['de', 'del', 'la', 'las', 'el', 'los', 'y', 'e', 'en', 'por', 'para', 'con', 'sin'];
	const CONSONANTS_BEFORE_ES = ['d', 'l', 'n', 'r'];

	// Las geografías se nombran en plural ('Departamentos') y no tienen un campo singular: se deriva por reglas.
	// Solo se singulariza el sintagma nominal inicial: lo que sigue al primer conector ('de', 'del', ...) queda igual.
	public static function Singular($pluralCaption)
	{
		$words = preg_split('/\s+/u', trim($pluralCaption), -1, PREG_SPLIT_NO_EMPTY);
		$result = [];
		$inNounPhrase = true;
		foreach ($words as $word)
		{
			if (in_array(mb_strtolower($word), self::CONNECTORS, true))
				$inNounPhrase = false;
			if ($inNounPhrase)
				$result[] = self::SingularWord($word);
			else
				$result[] = $word;
		}
		return implode(' ', $result);
	}

	// Quita del nombre el sufijo ' por <nivel>' o ', <nivel>' cuando coincide con el nivel actual del dataset.
	public static function StripLevelSuffix($name, $levelCaption)
	{
		$singular = self::Singular($levelCaption);
		if ($singular === '')
			return $name;
		$level = preg_quote($singular, '/') . '|' . preg_quote(mb_strtolower(trim($levelCaption)), '/');
		$pattern = '/(\s+por\s+|\s*,\s*)(' . $level . ')\s*$/iu';
		$stripped = preg_replace($pattern, '', $name);
		if ($stripped === null)
			throw new ErrorException('No se pudo interpretar el nombre del dataset.');
		if (trim($stripped) === '')
			return $name;
		return rtrim($stripped);
	}

	public static function BuildName($sourceCaption, $sourceLevelCaption, $targetLevelCaption)
	{
		$base = trim($sourceCaption);
		if ($sourceLevelCaption !== null)
			$base = self::StripLevelSuffix($base, $sourceLevelCaption);
		$suffix = ' por ' . self::Singular($targetLevelCaption);
		$maxBaseLength = self::MAX_CAPTION_LENGTH - self::DUPLICATE_SUFFIX_RESERVE - mb_strlen($suffix);
		if (mb_strlen($base) > $maxBaseLength)
			$base = rtrim(mb_substr($base, 0, $maxBaseLength));
		return $base . $suffix;
	}

	private static function SingularWord($word)
	{
		if (self::IsAcronym($word))
			return $word;
		$lower = mb_strtolower($word);
		$length = mb_strlen($lower);
		if ($length > 4 && mb_substr($lower, -4) === 'ones')
			return mb_substr($lower, 0, -4) . 'ón';
		if ($length > 3 && mb_substr($lower, -3) === 'ces')
			return mb_substr($lower, 0, -3) . 'z';
		if ($length > 3 && mb_substr($lower, -2) === 'es' && in_array(mb_substr($lower, -3, 1), self::CONSONANTS_BEFORE_ES, true))
			return mb_substr($lower, 0, -2);
		if ($length > 2 && mb_substr($lower, -1) === 's')
			return mb_substr($lower, 0, -1);
		return $lower;
	}

	private static function IsAcronym($word)
	{
		return mb_strlen($word) > 1 && $word === mb_strtoupper($word) && $word !== mb_strtolower($word);
	}
}
