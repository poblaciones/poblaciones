<?php

namespace helena\services\content;

use helena\classes\App;
use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

class VideoService extends BaseService
{
	public const PAGE_SIZE = 24;
	private const SAME_TOPIC_LIMIT = 8;

	public function GetVideo(string $slug) : array
	{
		Profiling::BeginTimer();
		$model = new VideoModel();
		$video = $model->FindPublished($slug);
		if ($video === null)
			throw new PublicException('El video no está disponible.');
		$video = VideoLinkMarks::ApplyTo($video);
		$videoId = intval($video['Id']);

		$video['TopicIds'] = $model->TopicIds($videoId);
		$video['Sources'] = $this->AvailableSources($model->Sources($videoId));
		$video['Chapters'] = $model->Chapters($videoId);
		$video['Shorts'] = $model->PublishedShortsOf($videoId);
		$video['LongVideo'] = null;
		if ($video['LongVideoId'] !== null)
		{
			$longVideo = $model->Find(intval($video['LongVideoId']));
			if ($longVideo !== null && $longVideo['Status'] === 'P')
				$video['LongVideo'] = $longVideo;
		}
		$video['SameTopic'] = $this->SameTopic($video);
		Profiling::EndTimer();
		return $video;
	}

	public function GetVideos(?string $typeSlug, ?string $topicSlug, ?bool $isVertical, int $offset) : array
	{
		$videos = (new VideoModel())->Published($typeSlug, $topicSlug, $isVertical, max(0, $offset), self::PAGE_SIZE + 1);
		$hasMore = count($videos) > self::PAGE_SIZE;
		return ['Videos' => array_slice($videos, 0, self::PAGE_SIZE), 'HasMore' => $hasMore];
	}

	/** Cartografías y videos del primer tema del video que no estén ya en la página. */
	private function SameTopic(array $video) : ?array
	{
		Profiling::BeginTimer();
		if (count($video['TopicIds']) === 0)
		{
			Profiling::EndTimer();
			return null;
		}
		$topic = App::Db()->fetchAssoc("SELECT lgr_id AS Id, lgr_caption AS Caption, lgr_slug AS Slug FROM metric_group
			WHERE lgr_id = ? AND lgr_slug IS NOT NULL", [$video['TopicIds'][0]]);
		if ($topic === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$works = WorkCards::Build((new PublicWorkModel())->OfTopic(intval($topic['Id']), self::SAME_TOPIC_LIMIT));
		$shownIds = $this->AlreadyShownIds($video);
		$videos = [];
		foreach ((new VideoModel())->Published(null, $topic['Slug'], null, 0, self::PAGE_SIZE) as $candidate)
		{
			if (!in_array($candidate['Id'], $shownIds) && count($videos) < self::SAME_TOPIC_LIMIT)
				$videos[] = $candidate;
		}
		if (count($works) === 0 && count($videos) === 0)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = ['Caption' => $topic['Caption'], 'Slug' => $topic['Slug'], 'Works' => $works, 'Videos' => $videos];
		Profiling::EndTimer();
		return $result;
	}

	/** Una cartografía o delimitación que no está en esta base no se muestra. */
	private function AvailableSources(array $sources) : array
	{
		return array_values(array_filter($sources, function (array $source) {
			return $source['WorkCaption'] !== null || $source['BoundaryCaption'] !== null;
		}));
	}

	private function AlreadyShownIds(array $video) : array
	{
		$ids = [$video['Id']];
		foreach ($video['Shorts'] as $short)
			$ids[] = $short['Id'];
		if ($video['LongVideo'] !== null)
			$ids[] = $video['LongVideo']['Id'];
		return $ids;
	}
}
