<?php

namespace helena\services\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Antes de borrar un borrador hay que soltar estas referencias: la base no admite SET NULL sobre columnas calculadas. */
class ContentReferences
{
	public static function ReleaseDraftWork(int $draftWorkId) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("UPDATE content_page SET cpa_work_id = NULL WHERE cpa_draft_work_id = ?", [$draftWorkId]);
		Profiling::EndTimer();
	}

	public static function ReleaseDraftMetric(int $draftMetricId) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("UPDATE content_measure SET cme_metric_id = NULL WHERE cme_draft_metric_id = ?", [$draftMetricId]);
		Profiling::EndTimer();
	}
}
