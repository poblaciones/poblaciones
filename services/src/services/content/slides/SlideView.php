<?php

namespace helena\services\content\slides;

use helena\classes\Links;
use helena\db\content\PublicWorkModel;
use helena\services\content\WorkCards;

/** Lo que el navegador necesita para dibujar una lámina. */
class SlideView
{
	public static function Build(array $row) : array
	{
		$recipe = json_decode($row['csl_recipe'], true);
		$text = self::TextOf($row, $recipe);
		$ret = ['Id' => intval($row['csl_id']), 'Type' => $row['csl_type'], 'Text' => $text,
			'Parts' => self::Split($text, self::Figure($recipe)), 'Detail' => $recipe['Detail'], 'Drawing' => $recipe['Drawing'],
			'Edition' => $recipe['Edition'], 'WorkId' => null, 'BoundaryId' => null, 'Source' => null, 'Card' => null,
			'MapUrl' => null];
		if ($row['csl_work_id'] !== null)
			return self::AddWork($ret, intval($row['csl_work_id']));
		if ($row['csl_boundary_id'] !== null)
			$ret['BoundaryId'] = intval($row['csl_boundary_id']);
		return $ret;
	}

	private static function TextOf(array $row, array $recipe) : string
	{
		if ($row['csl_custom_text'] !== null)
			return SlidePhrases::Fill($row['csl_custom_text'], $recipe['Slots']);
		return SlidePhrases::Fill($recipe['Template'], $recipe['Slots']);
	}

	/** La cifra que se destaca en la frase. */
	private static function Figure(array $recipe) : ?string
	{
		$slots = $recipe['Slots'];
		if (array_key_exists('N', $slots))
		{
			$head = '1';
			if ($recipe['Drawing']['Highlighted'] > 1)
				$head = $slots['k'];
			return $head . ' de cada ' . $slots['N'];
		}
		if (array_key_exists('p', $slots))
			return $slots['p'] . ' %';
		return $slots['cantidad'] ?? null;
	}

	/** @return array [antes, cifra, después] */
	private static function Split(string $text, ?string $figure) : array
	{
		if ($figure === null)
			return [$text, '', ''];
		$position = mb_strpos($text, $figure);
		if ($position === false)
			return [$text, '', ''];
		return [trim(mb_substr($text, 0, $position)), $figure, trim(mb_substr($text, $position + mb_strlen($figure)))];
	}

	private static function AddWork(array $slide, int $workId) : array
	{
		$rows = (new PublicWorkModel())->ByIds([$workId]);
		if (count($rows) === 0)
			return $slide;
		$card = WorkCards::Build($rows)[0];
		$source = $card['Caption'];
		if ((string) $card['Period'] !== '' && !str_contains($source, (string) $card['Period']))
			$source .= ', ' . $card['Period'];
		$slide['WorkId'] = $workId;
		$slide['Card'] = $card;
		$slide['Source'] = $source;
		$slide['MapUrl'] = Links::GetWorkUrl($workId);
		return $slide;
	}
}
