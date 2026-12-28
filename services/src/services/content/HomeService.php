<?php

namespace helena\services\content;

use helena\db\content\PublicWorkModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;

class HomeService extends BaseService
{
	private const RECENT_COUNT = 16;

	/** Cartografías y delimitaciones publicadas últimamente, mezcladas por fecha. */
	public function GetRecent() : array
	{
		Profiling::BeginTimer();
		$model = new PublicWorkModel();
		$items = [];
		foreach (WorkCards::Build($model->Recent(self::RECENT_COUNT)) as $card)
		{
			$card['Type'] = 'work';
			$items[] = $card;
		}
		foreach ($model->RecentBoundaries(self::RECENT_COUNT) as $boundary)
			$items[] = ['Type' => 'boundary', 'Id' => intval($boundary['Id']), 'Caption' => $boundary['Caption'],
				'OnlineSince' => $boundary['OnlineSince'], 'Cover' => null, 'HasImage' => false, 'Image' => null, 'Topic' => null, 'Period' => null];
		usort($items, fn ($a, $b) => strcmp((string) $b['OnlineSince'], (string) $a['OnlineSince']));
		Profiling::EndTimer();
		return array_slice($items, 0, self::RECENT_COUNT);
	}
}
