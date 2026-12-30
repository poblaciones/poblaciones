<?php

namespace helena\services\content;

use helena\classes\App;
use helena\classes\VersionUpdater;
use minga\framework\Profiling;

/** Marca como pendiente lo calculado a partir de una cartografía que cambió. */
class ContentInvalidation
{
	public static function WorkChanged(int $workId) : void
	{
		Profiling::BeginTimer();
		if (!App::Settings()->Content()->Enabled)
		{
			Profiling::EndTimer();
			return;
		}
		App::Db()->execute("UPDATE content_calculation SET cca_status = 'P', cca_update = NOW()
			WHERE cca_kind = 'values' AND cca_work_id = ?", [$workId]);
		VersionUpdater::Increment('CONTENT_PLACES');
		// Las láminas se filtran por visibilidad al mostrarse: solo hace falta renovar la caché.
		VersionUpdater::Increment('CONTENT_SLIDES');
		Profiling::EndTimer();
	}

	/** Al revocar, borrar o volver privada una cartografía, sus cifras salen del sitio en el acto. */
	public static function WorkHidden(int $workId) : void
	{
		Profiling::BeginTimer();
		if (!App::Settings()->Content()->Enabled)
		{
			Profiling::EndTimer();
			return;
		}
		App::Db()->execute("DELETE content_place_value FROM content_place_value
			JOIN content_measure_category_source ON cms_measure_category_id = cpv_measure_category_id
			JOIN metric_version ON mvr_id = cms_metric_version_id AND mvr_work_id = ?
			JOIN content_edition ON ced_id = cpv_edition_id AND ced_edition = mvr_caption", [$workId]);
		self::WorkChanged($workId);
		self::ExpireVideographies();
		Profiling::EndTimer();
	}

	/** Cada videografía guardada se vuelve a componer la próxima vez que se la pide. */
	public static function ExpireVideographies() : void
	{
		VersionUpdater::Increment('CONTENT_VIDEOGRAPHIES');
	}
}
