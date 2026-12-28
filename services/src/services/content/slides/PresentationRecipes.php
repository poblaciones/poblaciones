<?php

namespace helena\services\content\slides;

use helena\classes\App;
use minga\framework\Profiling;

/** La lámina de título y resumen de toda cartografía indexada y de toda delimitación pública. */
class PresentationRecipes
{
	private const DETAIL_LENGTH = 180;

	/** @return SlideRecipe|null null si la cartografía no está publicada e indexada */
	public static function ForWork(int $workId) : ?SlideRecipe
	{
		Profiling::BeginTimer();
		$work = App::Db()->fetchAssoc("SELECT met_title AS Caption, met_abstract AS Abstract
			FROM work JOIN metadata ON met_id = wrk_metadata_id
			WHERE wrk_id = ? AND wrk_is_private = 0 AND wrk_is_indexed = 1", [$workId]);
		if (!$work)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = self::Recipe($work, ['Kind' => 'cover', 'WorkId' => $workId]);
		Profiling::EndTimer();
		return $result;
	}

	public static function ForBoundary(int $boundaryId) : ?SlideRecipe
	{
		Profiling::BeginTimer();
		$boundary = App::Db()->fetchAssoc("SELECT bou_caption AS Caption, met_abstract AS Abstract
			FROM boundary
			JOIN boundary_version ON bvr_boundary_id = bou_id
			JOIN metadata ON met_id = bvr_metadata_id
			WHERE bou_id = ? AND bou_is_private = 0 ORDER BY met_online_since DESC LIMIT 1", [$boundaryId]);
		if (!$boundary)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = self::Recipe($boundary, ['Kind' => 'boundary', 'BoundaryId' => $boundaryId]);
		Profiling::EndTimer();
		return $result;
	}

	private static function Recipe(array $row, array $drawing) : SlideRecipe
	{
		$recipe = new SlideRecipe(SlideRecipe::TYPE_PRESENTATION, '{título}');
		$recipe->Slots = ['título' => $row['Caption']];
		$recipe->Detail = self::Shorten((string) $row['Abstract']);
		$recipe->Drawing = $drawing;
		return $recipe;
	}

	private static function Shorten(string $text) : string
	{
		$plain = trim(preg_replace('/\s+/u', ' ', html_entity_decode(strip_tags($text), ENT_QUOTES, 'UTF-8')));
		if (mb_strlen($plain) <= self::DETAIL_LENGTH)
			return $plain;
		$cut = mb_substr($plain, 0, self::DETAIL_LENGTH);
		$lastSpace = mb_strrpos($cut, ' ');
		return rtrim(mb_substr($cut, 0, $lastSpace), ',;:.') . '…';
	}
}
