<?php

namespace helena\services\content;

use helena\classes\App;
use helena\db\content\PublicWorkModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;

class HomeService extends BaseService
{
	private const RECENT_COUNT = 16;
	private const TOPIC_PAGE_SIZE = 24;

	/** Cartografías indexadas de un tema, de las más nuevas a las más viejas, por tramos. */
	public function GetTopicWorks(string $topicSlug, int $offset) : array
	{
		Profiling::BeginTimer();
		$works = [];
		$topic = App::Db()->fetchAssoc("SELECT lgr_id AS Id FROM metric_group WHERE lgr_slug = ?", [$topicSlug]);
		if ($topic !== null)
		{
			// Se pide una de más para saber si quedan.
			$rows = (new PublicWorkModel())->OfTopic(intval($topic['Id']), self::TOPIC_PAGE_SIZE + 1, max(0, $offset), true);
			foreach (WorkCards::Build($rows) as $card)
			{
				$card['Type'] = 'work';
				$works[] = $card;
			}
		}
		$result = ['Works' => array_slice($works, 0, self::TOPIC_PAGE_SIZE), 'HasMore' => count($works) > self::TOPIC_PAGE_SIZE];
		Profiling::EndTimer();
		return $result;
	}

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
