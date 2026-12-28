<?php

namespace helena\services\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Arma las tarjetas de cartografías a partir de las filas de PublicWorkModel. */
class WorkCards
{
	public static function Build(array $rows) : array
	{
		$topics = self::TopicsById();
		$cards = [];
		foreach ($rows as $row)
		{
			$card = ['Id' => intval($row['Id']), 'Caption' => $row['Caption'], 'Period' => $row['Period'],
				'OnlineSince' => $row['OnlineSince'], 'Cover' => null, 'HasImage' => intval($row['HasImage']) === 1,
				'Image' => $row['ImagePath'],
				'Topic' => null];
			if ($row['VideoCover'] !== null)
			{
				[$path, $version] = explode('|', $row['VideoCover']);
				$card['Cover'] = ['Path' => $path, 'Version' => $version];
			}
			if (array_key_exists(intval($row['MetricGroupId']), $topics))
				$card['Topic'] = $topics[intval($row['MetricGroupId'])];
			$cards[] = $card;
		}
		return $cards;
	}

	private static function TopicsById() : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT lgr_id AS Id, lgr_caption AS Caption, lgr_palette AS Palette
			FROM metric_group WHERE lgr_slug IS NOT NULL");
		$topics = [];
		foreach ($rows as $row)
			$topics[intval($row['Id'])] = ['Caption' => $row['Caption'], 'Palette' => $row['Palette']];
		Profiling::EndTimer();
		return $topics;
	}
}
