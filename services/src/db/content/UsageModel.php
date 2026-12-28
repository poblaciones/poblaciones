<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

class UsageModel
{
	public function Add(int $videoId, string $month, int $plays, int $halves, int $ends, int $bytes) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("INSERT INTO content_video_usage (cvs_video_id, cvs_month, cvs_plays, cvs_halves, cvs_ends, cvs_bytes)
			VALUES (?, ?, ?, ?, ?, ?)
			ON DUPLICATE KEY UPDATE cvs_plays = cvs_plays + VALUES(cvs_plays), cvs_halves = cvs_halves + VALUES(cvs_halves),
				cvs_ends = cvs_ends + VALUES(cvs_ends), cvs_bytes = cvs_bytes + VALUES(cvs_bytes)",
			[$videoId, $month, $plays, $halves, $ends, $bytes]);
		Profiling::EndTimer();
	}

	public function ByMonth(string $month) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvi_id AS Id, cvi_caption AS Caption, cvs_plays AS Plays, cvs_halves AS Halves,
				cvs_ends AS Ends, cvs_bytes AS Bytes
			FROM content_video_usage JOIN content_video ON cvi_id = cvs_video_id
			WHERE cvs_month = ? ORDER BY cvs_bytes DESC", [$month]);
		Profiling::EndTimer();
		return $result;
	}

	public function Totals() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvs_month AS Month, SUM(cvs_plays) AS Plays, SUM(cvs_bytes) AS Bytes
			FROM content_video_usage GROUP BY cvs_month ORDER BY cvs_month DESC");
		Profiling::EndTimer();
		return $result;
	}
}
