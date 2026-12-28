<?php

namespace helena\services\content;

use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\db\content\VideographyPlaceModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Dos partes de candidatos por página. El navegador quita lo visto hace poco y muestra los primeros de cada parte,
 *  así que aquí se entregan más de los que se muestran. El orden depende solo de la página: al volver es el mismo. */
class SuggestionService extends BaseService
{
	private const CANDIDATES = 10;
	// Cada una se compone la primera vez: se ofrecen pocas.
	private const VIDEOGRAPHIES = 6;
	private const POOL = 60;
	// Tipos sembrados por la migración que se prefieren entre los videos variados. Si no existen, se completa con otros.
	private const VARIED_TYPE_SLUGS = ['tutoriales', 'cartografias', 'casos'];

	private string $pageKey;

	public function GetSuggestions(string $page, int $id) : array
	{
		Profiling::BeginTimer();
		$this->pageKey = $page . '/' . $id;
		if ($page === 'place' || $page === 'placeList')
			$parts = [$this->Videographies($page, $id), $this->Varied()];
		else if ($page === 'work')
			$parts = $this->ForWork($id);
		else if ($page === 'video')
			$parts = $this->ForVideo($id);
		else
			throw new PublicException('La página no tiene sugerencias.');
		Profiling::EndTimer();
		return ['Parts' => $parts];
	}

	/** Candidatos para seguir el recorrido vertical. $kind: «place» o «video». */
	public function GetViewerQueue(string $kind, int $id) : array
	{
		Profiling::BeginTimer();
		$this->pageKey = 'viewer/' . $kind . '/' . $id;
		$videographyService = new VideographyService();
		$covers = [];
		if ($kind === 'place')
			$covers = $videographyService->CoversOfPlaces((new VideographyPlaceModel())->NearbyItems($id), self::VIDEOGRAPHIES);
		if (count($covers) < self::VIDEOGRAPHIES)
			$covers = array_merge($covers, $videographyService->GetDailyCovers(date('Y-m-d'))['Covers']);
		$videos = [];
		foreach ($this->Rotate((new VideoModel())->Published(null, null, true, 0, self::POOL)) as $video)
		{
			if ($kind !== 'video' || intval($video['Id']) !== $id)
				$videos[] = self::VideoItem($video);
		}
		Profiling::EndTimer();
		return ['Videographies' => array_map([self::class, 'VideographyItem'], $covers), 'Videos' => $videos];
	}

	private function ForWork(int $workId) : array
	{
		$model = new PublicWorkModel();
		$videos = [];
		$shownInHeader = WorkPageService::MainVideo($workId);
		foreach ($model->VideosOfWorks([$workId]) as $videoId)
		{
			$video = (new VideoModel())->Find(intval($videoId));
			if ($video !== null && $video['Status'] === 'P' && ($shownInHeader === null || $video['Id'] !== $shownInHeader['Id']))
				$videos[] = self::VideoItem($video);
		}
		$topicIds = [];
		$years = [];
		foreach ($model->TopicAndEditions($workId) as $row)
		{
			if ($row['TopicId'] !== null)
				$topicIds[] = intval($row['TopicId']);
			$year = TimelineService::YearOf($row['Edition']);
			if ($year !== null)
				$years[$year] = true;
		}
		$related = [];
		if (count($topicIds) > 0)
			$related = $model->OfTopic($topicIds[0], self::CANDIDATES);
		$related = array_merge($related, $model->OfYears(array_keys($years), self::CANDIDATES));
		$videos = array_slice($videos, 0, self::CANDIDATES);
		$sameTopic = $this->VideographyOfTopic($topicIds);
		// Va segunda para que figure entre las mostradas.
		array_splice($videos, 1, 0, $sameTopic);
		return [$videos, $this->WorkItems($related, [$workId])];
	}

	private function ForVideo(int $videoId) : array
	{
		$videoModel = new VideoModel();
		$workIds = [];
		foreach ($videoModel->Sources($videoId) as $source)
		{
			if ($source['WorkId'] !== null)
				$workIds[] = intval($source['WorkId']);
		}
		$used = $this->WorkItems((new PublicWorkModel())->ByIds($workIds), []);

		$topicIds = [];
		foreach ($workIds as $workId)
		{
			foreach ((new PublicWorkModel())->TopicAndEditions($workId) as $row)
			{
				if ($row['TopicId'] !== null)
					$topicIds[] = intval($row['TopicId']);
			}
		}
		// Lo del mismo tema ya figura al pie de la página del video.
		$others = $this->VideographyOfTopic($topicIds);
		$videos = $this->Rotate($videoModel->Published(null, null, null, 0, self::POOL));
		foreach ($videos as $video)
		{
			if (intval($video['Id']) !== $videoId && count($others) < self::CANDIDATES)
				$others[] = self::VideoItem($video);
		}
		return [$used, $others];
	}

	private function Videographies(string $page, int $id) : array
	{
		$model = new VideographyPlaceModel();
		if ($page === 'place')
			$itemIds = $model->NearbyItems($id);
		else
			$itemIds = $model->ChildItems($id, self::CANDIDATES);
		return array_map([self::class, 'VideographyItem'],
			(new VideographyService())->CoversOfPlaces($itemIds, self::VIDEOGRAPHIES));
	}

	private function VideographyOfTopic(array $topicIds) : array
	{
		$model = new VideographyPlaceModel();
		foreach ($topicIds as $topicId)
		{
			$topic = $model->TopicKeyOfMetricGroup($topicId);
			if ($topic !== null)
			{
				$cover = (new VideographyService())->CoverOfTopic($topic, $this->pageKey);
				if ($cover !== null)
					return [self::VideographyItem($cover)];
			}
		}
		return [];
	}

	private static function VideographyItem(array $cover) : array
	{
		return ['Kind' => 'videography', 'Key' => 'videography/' . $cover['PlaceId'] . '/' . $cover['Topic'], 'Data' => $cover];
	}

	/** Uno de cada tipo preferido y un vertical; después, los demás. */
	private function Varied() : array
	{
		$videos = $this->Rotate((new VideoModel())->Published(null, null, null, 0, self::POOL));
		$chosen = [];
		foreach (self::VARIED_TYPE_SLUGS as $slug)
		{
			$video = self::FirstOf($videos, function (array $video) use ($slug) {
				return $video['TypeSlug'] === $slug && intval($video['IsVertical']) === 0;
			});
			if ($video !== null)
				$chosen[$video['Id']] = $video;
		}
		$vertical = self::FirstOf($videos, function (array $video) {
			return intval($video['IsVertical']) === 1;
		});
		if ($vertical !== null)
			$chosen[$vertical['Id']] = $vertical;
		foreach ($videos as $video)
		{
			if (count($chosen) < self::CANDIDATES)
				$chosen[$video['Id']] = $video;
		}
		return array_map([self::class, 'VideoItem'], array_values($chosen));
	}

	private static function FirstOf(array $videos, callable $matches) : ?array
	{
		foreach ($videos as $video)
		{
			if ($matches($video))
				return $video;
		}
		return null;
	}

	private function Rotate(array $videos) : array
	{
		usort($videos, function (array $one, array $other) {
			return sha1($this->pageKey . '/' . $one['Id']) <=> sha1($this->pageKey . '/' . $other['Id']);
		});
		return $videos;
	}

	private function WorkItems(array $rows, array $excludedIds) : array
	{
		$items = [];
		foreach (WorkCards::Build($rows) as $card)
		{
			if (!in_array($card['Id'], $excludedIds) && count($items) < self::CANDIDATES)
				$items[$card['Id']] = ['Kind' => 'work', 'Key' => 'work/' . $card['Id'], 'Data' => $card];
		}
		return array_values($items);
	}

	private static function VideoItem(array $video) : array
	{
		return ['Kind' => 'video', 'Key' => 'video/' . $video['Id'], 'Data' => $video];
	}
}
