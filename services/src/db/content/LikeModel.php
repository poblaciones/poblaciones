<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** «Me gusta» de videos y videografías. Una videografía se identifica por su lugar y su tema. */
class LikeModel
{
	private const VIDEO_CONDITION = 'cvk_video_id = ?';
	private const VIDEOGRAPHY_CONDITION = 'cvk_clipping_region_item_id = ? AND cvk_topic = ?';

	public function CountOfVideo(int $videoId) : int
	{
		return $this->Count(self::VIDEO_CONDITION, [$videoId]);
	}

	public function CountOfVideography(int $itemId, string $topic) : int
	{
		return $this->Count(self::VIDEOGRAPHY_CONDITION, [$itemId, $topic]);
	}

	public function AddToVideo(int $videoId, string $visitor) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("INSERT IGNORE INTO content_like (cvk_video_id, cvk_visitor, cvk_date) VALUES (?, ?, NOW())", [$videoId, $visitor]);
		Profiling::EndTimer();
	}

	public function AddToVideography(int $itemId, string $topic, string $visitor) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("INSERT IGNORE INTO content_like (cvk_clipping_region_item_id, cvk_topic, cvk_visitor, cvk_date)
			VALUES (?, ?, ?, NOW())", [$itemId, $topic, $visitor]);
		Profiling::EndTimer();
	}

	public function RemoveFromVideo(int $videoId, string $visitor) : void
	{
		$this->Remove(self::VIDEO_CONDITION, [$videoId, $visitor]);
	}

	public function RemoveFromVideography(int $itemId, string $topic, string $visitor) : void
	{
		$this->Remove(self::VIDEOGRAPHY_CONDITION, [$itemId, $topic, $visitor]);
	}

	private function Count(string $condition, array $params) : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_like WHERE " . $condition, $params);
		Profiling::EndTimer();
		return $result;
	}

	private function Remove(string $condition, array $params) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("DELETE FROM content_like WHERE " . $condition . " AND cvk_visitor = ?", $params);
		Profiling::EndTimer();
	}
}
