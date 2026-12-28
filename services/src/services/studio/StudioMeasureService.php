<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\services\common\BaseService;
use helena\services\content\calculation\PendingCalculations;
use helena\services\content\calculation\SourceProposer;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Medidas, sus categorías y la variable de la que sale cada una en cada edición. */
class StudioMeasureService extends BaseService
{
	private const KINDS = ['P', 'T', 'C', 'R'];
	private const CHARTS = ['B', 'F', 'H'];

	public function GetMeasures() : array
	{
		Profiling::BeginTimer();
		$measures = App::Db()->fetchAll("SELECT cme_id AS Id, cme_metric_id AS MetricId, mtr_caption AS MetricCaption,
				cme_key AS MeasureKey, cme_caption AS Caption, cme_unit AS Unit, cme_kind AS Kind, cme_ratio_measure_id AS RatioMeasureId,
				cme_metric_group_id AS MetricGroupId, lgr_caption AS MetricGroupCaption, cme_chart AS Chart, cme_order AS SortOrder,
				(SELECT COUNT(*) FROM content_measure_category_source JOIN content_measure_category ON cmc_id = cms_measure_category_id
					WHERE cmc_measure_id = cme_id AND cms_status = 'P') AS Proposals
			FROM content_measure
			LEFT JOIN metric ON mtr_id = cme_metric_id
			LEFT JOIN metric_group ON lgr_id = cme_metric_group_id
			ORDER BY lgr_caption, cme_order, cme_id");
		$categories = App::Db()->fetchAll("SELECT cmc_id AS Id, cmc_measure_id AS MeasureId, cmc_caption AS Caption,
				cmc_table_caption AS TableCaption, cmc_search_caption AS SearchCaption
			FROM content_measure_category ORDER BY cmc_order, cmc_id");
		foreach ($measures as &$measure)
		{
			$measure['Categories'] = array_values(array_filter($categories, fn ($category) => $category['MeasureId'] == $measure['Id']));
		}
		unset($measure);
		$ret = [
			'Measures' => $measures,
			'Topics' => App::Db()->fetchAll("SELECT lgr_id AS Id, lgr_caption AS Caption FROM metric_group ORDER BY lgr_caption"),
		];
		Profiling::EndTimer();
		return $ret;
	}

	public function SearchMetrics(string $text) : array
	{
		Profiling::BeginTimer();
		if (mb_strlen(trim($text)) < 2)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT mtr_id AS Id, mtr_caption AS Caption,
				(SELECT GROUP_CONCAT(mvr_caption ORDER BY mvr_caption SEPARATOR ', ') FROM metric_version WHERE mvr_metric_id = mtr_id) AS Editions
			FROM metric WHERE mtr_caption LIKE ? ORDER BY mtr_caption LIMIT 30", ['%' . trim($text) . '%']);
		Profiling::EndTimer();
		return $result;
	}

	public function UpdateMeasure(array $measure) : string
	{
		Profiling::BeginTimer();
		$this->CheckMeasure($measure);
		$ratio = null;
		if ($measure['Kind'] === 'R')
			$ratio = intval($measure['RatioMeasureId']);
		$chart = null;
		if (in_array($measure['Chart'], self::CHARTS, true))
			$chart = $measure['Chart'];
		$values = [intval($measure['MetricId']), trim($measure['MeasureKey']), trim($measure['Caption']), trim($measure['Unit']),
			$measure['Kind'], $ratio, intval($measure['MetricGroupId']), $chart, intval($measure['SortOrder'])];
		$id = intval($measure['Id']);
		if ($id === 0)
		{
			App::Db()->execute("INSERT INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind,
					cme_ratio_measure_id, cme_metric_group_id, cme_chart, cme_order) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", $values);
			$id = App::Db()->lastInsertId();
		}
		else
		{
			App::Db()->execute("UPDATE content_measure SET cme_metric_id = ?, cme_key = ?, cme_caption = ?, cme_unit = ?, cme_kind = ?,
					cme_ratio_measure_id = ?, cme_metric_group_id = ?, cme_chart = ?, cme_order = ? WHERE cme_id = ?",
				array_merge($values, [$id]));
		}
		$this->SaveCategories($id, $measure['Categories']);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	private function CheckMeasure(array $measure) : void
	{
		Profiling::BeginTimer();
		if (intval($measure['MetricId']) === 0 || intval($measure['MetricGroupId']) === 0)
			throw new PublicException('Elija el indicador y el tema.');
		if (trim($measure['Caption']) === '' || trim($measure['Unit']) === '')
			throw new PublicException('Indique el nombre y qué se cuenta.');
		if (preg_match('/^[a-z0-9_]+$/', trim($measure['MeasureKey'])) !== 1)
			throw new PublicException('El nombre estable solo admite letras minúsculas sin acentos, números y guiones bajos.');
		if (!in_array($measure['Kind'], self::KINDS, true))
			throw new PublicException('La clase de medida no es válida.');
		if ($measure['Kind'] === 'R' && intval($measure['RatioMeasureId']) === 0)
			throw new PublicException('Elija la medida que se divide.');
		if (count($measure['Categories']) === 0)
			throw new PublicException('La medida necesita al menos una categoría.');
		$repeated = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_measure WHERE cme_key = ? AND cme_id <> ?",
			[trim($measure['MeasureKey']), intval($measure['Id'])]);
		if ($repeated > 0)
			throw new PublicException('Ya hay una medida con ese nombre estable.');
		Profiling::EndTimer();
	}

	private function SaveCategories(int $measureId, array $categories) : void
	{
		Profiling::BeginTimer();
		$keptIds = [];
		foreach (array_values($categories) as $order => $category)
		{
			$values = [trim((string) $category['Caption']), $order, $this->TextOrNull($category['TableCaption']),
				$this->TextOrNull($category['SearchCaption'])];
			$id = intval($category['Id']);
			if ($id === 0)
			{
				App::Db()->execute("INSERT INTO content_measure_category (cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption,
						cmc_measure_id) VALUES (?, ?, ?, ?, ?)", array_merge($values, [$measureId]));
				$id = App::Db()->lastInsertId();
			}
			else
			{
				App::Db()->execute("UPDATE content_measure_category SET cmc_caption = ?, cmc_order = ?, cmc_table_caption = ?,
						cmc_search_caption = ? WHERE cmc_id = ? AND cmc_measure_id = ?", array_merge($values, [$id, $measureId]));
			}
			$keptIds[] = intval($id);
		}
		// Las fuentes y los valores de una categoría quitada salen con ella.
		$marks = implode(',', array_fill(0, count($keptIds), '?'));
		App::Db()->execute("DELETE content_place_value FROM content_place_value
			JOIN content_measure_category ON cmc_id = cpv_measure_category_id
			WHERE cmc_measure_id = ? AND cmc_id NOT IN ($marks)", array_merge([$measureId], $keptIds));
		App::Db()->execute("DELETE FROM content_measure_category WHERE cmc_measure_id = ? AND cmc_id NOT IN ($marks)",
			array_merge([$measureId], $keptIds));
		Profiling::EndTimer();
	}

	private function TextOrNull(?string $text) : ?string
	{
		if ($text === null || trim($text) === '')
			return null;
		return trim($text);
	}

	public function DeleteMeasure(int $measureId) : string
	{
		Profiling::BeginTimer();
		$dependents = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_measure WHERE cme_ratio_measure_id = ?", [$measureId]);
		if ($dependents > 0)
			throw new PublicException('Otra medida se calcula a partir de esta: elimínela primero.');
		App::Db()->execute("DELETE content_place_value FROM content_place_value
			JOIN content_measure_category ON cmc_id = cpv_measure_category_id WHERE cmc_measure_id = ?", [$measureId]);
		App::Db()->execute("DELETE FROM content_measure WHERE cme_id = ?", [$measureId]);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	/** Las ediciones del indicador, las variables que se pueden elegir en cada una y lo elegido. */
	public function GetMeasureSources(int $measureId) : array
	{
		Profiling::BeginTimer();
		$measure = App::Db()->fetchAssoc("SELECT cme_metric_id, cme_kind FROM content_measure WHERE cme_id = ?", [$measureId]);
		$versions = App::Db()->fetchAll("SELECT mvr_id AS Id, mvr_caption AS Edition, met_title AS WorkCaption
			FROM metric_version JOIN work ON wrk_id = mvr_work_id JOIN metadata ON met_id = wrk_metadata_id
			WHERE mvr_metric_id = ? ORDER BY mvr_caption", [$measure['cme_metric_id']]);
		$proposer = new SourceProposer();
		foreach ($versions as &$version)
		{
			$version['Variables'] = [];
			$levelId = $proposer->DetailedLevel(intval($version['Id']), $measure['cme_kind']);
			if ($levelId !== null)
				$version['Variables'] = $this->Variables($levelId);
		}
		unset($version);
		$sources = App::Db()->fetchAll("SELECT cms_measure_category_id AS CategoryId, cms_metric_version_id AS VersionId,
				cms_variable_id AS VariableId, cms_factor AS Factor, cms_is_complement AS IsComplement, cms_is_excluded AS IsExcluded,
				cms_exclusion_reason AS ExclusionReason, cms_status AS Status
			FROM content_measure_category_source JOIN content_measure_category ON cmc_id = cms_measure_category_id
			WHERE cmc_measure_id = ? ORDER BY cms_id", [$measureId]);
		Profiling::EndTimer();
		return ['Versions' => $versions, 'Sources' => $sources];
	}

	private function Variables(int $levelId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT mvv_id AS Id, IFNULL(mvv_caption, dco_label) AS Caption
			FROM variable LEFT JOIN dataset_column ON dco_id = mvv_data_column_id
			WHERE mvv_metric_version_level_id = ? ORDER BY mvv_order", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Reemplaza las variables de una casilla de la cuadrícula. Lo que guarda una persona queda confirmado. */
	public function UpdateSources(int $categoryId, int $versionId, array $terms) : string
	{
		Profiling::BeginTimer();
		$filters = $this->ValueFilters($categoryId, $versionId);
		App::Db()->execute("DELETE FROM content_measure_category_source
			WHERE cms_measure_category_id = ? AND cms_metric_version_id = ?", [$categoryId, $versionId]);
		foreach ($terms as $term)
			$this->InsertSource($categoryId, $versionId, $term, $filters);
		$this->DeleteValues("cmc_id = ?", $categoryId, $versionId);
		PendingCalculations::MarkVersion($versionId);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	/** La pantalla no edita el filtro por categoría de un conteo: se conserva el que tenía cada variable. */
	private function ValueFilters(int $categoryId, int $versionId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cms_variable_id, cms_value_label_id FROM content_measure_category_source
			WHERE cms_measure_category_id = ? AND cms_metric_version_id = ?", [$categoryId, $versionId]);
		$result = array_column($rows, 'cms_value_label_id', 'cms_variable_id');
		Profiling::EndTimer();
		return $result;
	}

	private function InsertSource(int $categoryId, int $versionId, array $term, array $filters) : void
	{
		Profiling::BeginTimer();
		$levelId = App::Db()->fetchScalarIntNullable("SELECT mvl_id FROM variable
			JOIN metric_version_level ON mvl_id = mvv_metric_version_level_id
			WHERE mvv_id = ? AND mvl_metric_version_id = ?", [intval($term['VariableId']), $versionId]);
		if ($levelId === null)
			throw new PublicException('La variable no pertenece a esa edición.');
		$variableId = intval($term['VariableId']);
		$valueLabelId = null;
		if (isset($filters[$variableId]))
			$valueLabelId = $filters[$variableId];
		App::Db()->execute("INSERT INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id,
				cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_status, cms_value_label_id)
			VALUES (?, ?, ?, ?, ?, ?, 'C', ?)", [$categoryId, $versionId, $levelId, $variableId,
			intval($term['Factor']), intval((bool) $term['IsComplement']), $valueLabelId]);
		Profiling::EndTimer();
	}

	public function ConfirmProposals(int $measureId) : string
	{
		Profiling::BeginTimer();
		$versionIds = App::Db()->fetchAllColumn("SELECT DISTINCT cms_metric_version_id FROM content_measure_category_source
			JOIN content_measure_category ON cmc_id = cms_measure_category_id WHERE cmc_measure_id = ? AND cms_status = 'P'", [$measureId]);
		App::Db()->execute("UPDATE content_measure_category_source JOIN content_measure_category ON cmc_id = cms_measure_category_id
			SET cms_status = 'C' WHERE cmc_measure_id = ? AND cms_status = 'P'", [$measureId]);
		foreach ($versionIds as $versionId)
			PendingCalculations::MarkVersion(intval($versionId));
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function SetExclusion(int $measureId, int $versionId, bool $isExcluded, ?string $reason) : string
	{
		Profiling::BeginTimer();
		if ($isExcluded && $this->TextOrNull($reason) === null)
			throw new PublicException('Indique por qué la edición no es comparable.');
		if (!$isExcluded)
			$reason = null;
		App::Db()->execute("UPDATE content_measure_category_source JOIN content_measure_category ON cmc_id = cms_measure_category_id
			SET cms_is_excluded = ?, cms_exclusion_reason = ? WHERE cmc_measure_id = ? AND cms_metric_version_id = ?",
			[intval($isExcluded), $this->TextOrNull($reason), $measureId, $versionId]);
		if ($isExcluded)
			$this->DeleteValues("cmc_measure_id = ?", $measureId, $versionId);
		PendingCalculations::MarkVersion($versionId);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	/** @param string $condition condición fija sobre la categoría, escrita en este archivo. */
	private function DeleteValues(string $condition, int $id, int $versionId) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE content_place_value FROM content_place_value
			JOIN content_measure_category ON cmc_id = cpv_measure_category_id
			JOIN metric_version ON mvr_id = ?
			JOIN content_edition ON ced_id = cpv_edition_id AND ced_edition = mvr_caption
			WHERE $condition", [$versionId, $id]);
		Profiling::EndTimer();
	}
}
