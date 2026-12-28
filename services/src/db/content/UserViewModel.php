<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

class UserViewModel
{
	public function ForUser(int $userId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvu_content AS Content, cvu_date AS Date FROM content_user_view
			WHERE cvu_user_id = ? ORDER BY cvu_date DESC LIMIT " . $limit, [$userId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Conserva la fecha más reciente entre la guardada y la recibida. */
	public function Save(int $userId, string $content, string $date) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("INSERT INTO content_user_view (cvu_user_id, cvu_content, cvu_date) VALUES (?, ?, ?)
			ON DUPLICATE KEY UPDATE cvu_date = GREATEST(cvu_date, VALUES(cvu_date))", [$userId, $content, $date]);
		Profiling::EndTimer();
	}
}
