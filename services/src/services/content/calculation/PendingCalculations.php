<?php

namespace helena\services\content\calculation;

use helena\classes\App;

/** Lo que quedó sin recalcular después de una edición. */
class PendingCalculations
{
	public static function MarkVersion(int $versionId) : void
	{
		App::Db()->execute("INSERT INTO content_calculation (cca_kind, cca_metric_version_id, cca_work_id, cca_status, cca_update)
			SELECT 'values', mvr_id, mvr_work_id, 'P', NOW() FROM metric_version WHERE mvr_id = ?
			ON DUPLICATE KEY UPDATE cca_status = 'P', cca_update = NOW()", [$versionId]);
	}

	/** Cambiar un nivel altera la lista de lugares: exige recalcular todo. */
	public static function MarkPlaces() : void
	{
		// La fila de lugares no tiene versión, y la clave única no alcanza a las columnas nulas.
		self::ClearPlaces();
		App::Db()->execute("INSERT INTO content_calculation (cca_kind, cca_status, cca_update) VALUES ('places', 'P', NOW())");
	}

	public static function ClearPlaces() : void
	{
		App::Db()->execute("DELETE FROM content_calculation WHERE cca_kind = 'places'");
	}

	public static function ArePlacesPending() : bool
	{
		return App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_calculation WHERE cca_kind = 'places'") > 0;
	}
}
