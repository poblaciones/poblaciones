<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use minga\framework\Profiling;

/**
 * Cuando se publica una edición nueva de un indicador que alimenta una medida, propone sus variables:
 * las que usan la misma columna de datos que la edición anterior o, si no, tienen el mismo nombre.
 * Las propuestas no se muestran hasta que un administrador las confirma.
 */
class SourceProposer
{
	public function ProposeForWork(int $workId) : int
	{
		Profiling::BeginTimer();
		$versions = App::Db()->fetchAll("SELECT mvr_id, mvr_metric_id, mvr_caption FROM metric_version
			WHERE mvr_work_id = ? AND mvr_metric_id IN (SELECT cme_metric_id FROM content_measure)", [$workId]);
		$proposed = 0;
		foreach ($versions as $version)
			$proposed += $this->ProposeForVersion($version);
		Profiling::EndTimer();
		return $proposed;
	}

	private function ProposeForVersion(array $version) : int
	{
		Profiling::BeginTimer();
		$categories = App::Db()->fetchAll("SELECT cmc_id, cme_kind FROM content_measure_category
			JOIN content_measure ON cme_id = cmc_measure_id
			WHERE cme_metric_id = ? AND NOT EXISTS (SELECT 1 FROM content_measure_category_source
				WHERE cms_measure_category_id = cmc_id AND cms_metric_version_id = ?)", [$version['mvr_metric_id'], $version['mvr_id']]);
		if (count($categories) === 0)
		{
			Profiling::EndTimer();
			return 0;
		}

		$levelId = $this->DetailedLevel(intval($version['mvr_id']), $categories[0]['cme_kind']);
		if ($levelId === null)
		{
			Profiling::EndTimer();
			return 0;
		}
		$variables = $this->Variables($levelId);

		$proposed = 0;
		foreach ($categories as $category)
			$proposed += $this->ProposeForCategory($category, $version, $levelId, $variables);
		Profiling::EndTimer();
		return $proposed;
	}

	private function ProposeForCategory(array $category, array $version, int $levelId, array $variables) : int
	{
		Profiling::BeginTimer();
		$previousSources = App::Db()->fetchAll("SELECT cms_variable_id, cms_factor, cms_is_complement, cms_value_label_id, cms_metric_version_id
			FROM content_measure_category_source
			WHERE cms_measure_category_id = ? AND cms_status = 'C' AND cms_is_excluded = 0
			AND cms_metric_version_id = (SELECT MAX(cms_metric_version_id) FROM content_measure_category_source
				WHERE cms_measure_category_id = ? AND cms_status = 'C' AND cms_is_excluded = 0)",
			[$category['cmc_id'], $category['cmc_id']]);
		$proposed = 0;
		foreach ($previousSources as $source)
		{
			$match = $this->FindMatch($this->Variable(intval($source['cms_variable_id'])), $variables);
			$valueLabelId = null;
			if ($match !== null && $source['cms_value_label_id'] !== null)
			{
				$valueLabelId = $this->MatchingValueLabel(intval($source['cms_value_label_id']), $match);
				if ($valueLabelId === null)
					$match = null;
			}
			if ($match !== null)
			{
				App::Db()->execute("INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id,
						cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_status, cms_value_label_id)
					VALUES (?, ?, ?, ?, ?, ?, 'P', ?)", [$category['cmc_id'], $version['mvr_id'], $levelId, $match,
					$source['cms_factor'], $source['cms_is_complement'], $valueLabelId]);
				$proposed++;
			}
		}
		Profiling::EndTimer();
		return $proposed;
	}

	private function FindMatch(?array $previous, array $variables) : ?int
	{
		if ($previous === null)
			return null;
		foreach ($variables as $variable)
		{
			if ($previous['ColumnName'] !== null && $variable['ColumnName'] === $previous['ColumnName'])
				return intval($variable['Id']);
		}
		foreach ($variables as $variable)
		{
			if ($variable['Caption'] === $previous['Caption'])
				return intval($variable['Id']);
		}
		return null;
	}

	private function MatchingValueLabel(int $previousLabelId, int $variableId) : ?int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarIntNullable("SELECT current.vvl_id FROM variable_value_label AS previous
			JOIN variable_value_label AS current ON current.vvl_caption = previous.vvl_caption
			WHERE previous.vvl_id = ? AND current.vvl_variable_id = ? LIMIT 1", [$previousLabelId, $variableId]);
		Profiling::EndTimer();
		return $result;
	}

	/** El nivel más detallado con geografía: el de ubicaciones para los conteos, el de áreas para el resto. */
	public function DetailedLevel(int $versionId, string $measureKind) : ?int
	{
		Profiling::BeginTimer();
		$type = 'D';
		if ($measureKind === 'C')
			$type = 'L';
		$result = App::Db()->fetchScalarIntNullable("SELECT mvl_id FROM metric_version_level
			JOIN dataset ON dat_id = mvl_dataset_id JOIN geography ON geo_id = dat_geography_id
			WHERE mvl_metric_version_id = ? AND dat_type = ? ORDER BY geo_min_zoom DESC LIMIT 1", [$versionId, $type]);
		Profiling::EndTimer();
		return $result;
	}

	private function Variables(int $levelId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT mvv_id AS Id, IFNULL(mvv_caption, dco_label) AS Caption, dco_variable AS ColumnName
			FROM variable LEFT JOIN dataset_column ON dco_id = mvv_data_column_id
			WHERE mvv_metric_version_level_id = ? ORDER BY mvv_order", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	private function Variable(int $variableId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT IFNULL(mvv_caption, dco_label) AS Caption, dco_variable AS ColumnName
			FROM variable LEFT JOIN dataset_column ON dco_id = mvv_data_column_id WHERE mvv_id = ?", [$variableId]);
		Profiling::EndTimer();
		return $result;
	}
}
