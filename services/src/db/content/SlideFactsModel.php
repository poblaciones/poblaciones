<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Indicadores publicados de una cartografía y sus datos, para generar láminas. */
class SlideFactsModel
{
	/** La edición más reciente de cada indicador que publica la cartografía, salvo los indicadores con una
	 *  edición posterior en otra cartografía indexada: a esos les corresponde a esa otra. */
	public function LatestVersionsOfWork(int $workId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT mvr_id AS VersionId, mvr_metric_id AS MetricId, mtr_caption AS MetricName,
				mvr_caption AS Edition
			FROM metric_version AS own JOIN metric ON mtr_id = mvr_metric_id
			WHERE mvr_work_id = ? AND NOT EXISTS (SELECT 1 FROM metric_version AS newer
				JOIN work ON wrk_id = newer.mvr_work_id AND wrk_is_private = 0 AND wrk_is_indexed = 1
				WHERE newer.mvr_metric_id = own.mvr_metric_id AND newer.mvr_caption > own.mvr_caption)
			ORDER BY mvr_metric_id, mvr_caption", [$workId]);
		$latest = [];
		foreach ($rows as $row)
			$latest[$row['MetricId']] = $row;
		$result = array_values($latest);
		Profiling::EndTimer();
		return $result;
	}

	/** Las ediciones anteriores del indicador, de cualquier cartografía pública, la más reciente primero. */
	public function PreviousVersions(int $metricId, string $edition) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT mvr_id AS VersionId, mvr_caption AS Edition
			FROM metric_version JOIN work ON wrk_id = mvr_work_id
			WHERE mvr_metric_id = ? AND mvr_caption < ? AND wrk_is_private = 0
			ORDER BY mvr_caption DESC", [$metricId, $edition]);
		Profiling::EndTimer();
		return $result;
	}

	/** El nivel más detallado: los niveles se ordenan de mayor a menor agregación. */
	public function DetailLevel(int $versionId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT mvl_id AS LevelId, dat_id AS DatasetId, dat_table AS DatasetTable,
				dat_type AS DatasetType, dat_geography_id AS GeographyId, (dat_partition_column_id IS NOT NULL AND dat_partition_mandatory = 1) AS PartitionMandatory,
				dat_code_column_id IS NOT NULL AS HasCode
			FROM metric_version_level
			JOIN dataset ON dat_id = mvl_dataset_id
			JOIN geography ON geo_id = dat_geography_id
			WHERE mvl_metric_version_id = ?
			ORDER BY geo_min_zoom DESC LIMIT 1", [$versionId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Variables(int $levelId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT mvv_id AS Id, mvv_caption AS Name, mvv_normalization AS Normalization,
				mvv_normalization_scale AS Scale, vsy_cut_mode AS CutMode, IFNULL(dco_decimals, 0) AS Decimals
			FROM variable
			JOIN symbology ON vsy_id = mvv_symbology_id
			LEFT JOIN dataset_column ON dco_id = mvv_data_column_id
			WHERE mvv_metric_version_level_id = ?
			ORDER BY mvv_is_default DESC, mvv_order, mvv_id", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	public function ValueLabels(int $variableId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vvl_id AS Id, vvl_caption AS Caption, vvl_fill_color AS Color
			FROM variable_value_label WHERE vvl_variable_id = ? AND vvl_visible = 1 ORDER BY vvl_order, vvl_id", [$variableId]);
		Profiling::EndTimer();
		return $result;
	}

	/** La partición obligatoria hace que sumar todas cuente varias veces lo mismo. */
	public function FirstPartition(string $datasetTable) : ?int
	{
		Profiling::BeginTimer();
		$partition = App::Db()->fetchScalar("SELECT MIN(sna_partition) FROM " . self::SnapshotTable($datasetTable));
		if ($partition === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = intval($partition);
		Profiling::EndTimer();
		return $result;
	}

	/** El ítem del nivel que reúne más registros del dataset. */
	public function LargestItem(string $datasetTable, array $regionIds) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT cgv_clipping_region_item_id AS ItemId, COUNT(*) AS Total
			FROM " . self::SnapshotTable($datasetTable) . "
			JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id
			WHERE cgv_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ")
			GROUP BY cgv_clipping_region_item_id ORDER BY Total DESC LIMIT 1", $regionIds);
		Profiling::EndTimer();
		return $result;
	}

	/** Una muestra pareja de puntos: el dibujo no necesita todos. */
	public function Points(string $datasetTable, int $itemId, int $total, int $maximum) : array
	{
		Profiling::BeginTimer();
		$step = max(1, intval(ceil($total / $maximum)));
		$result = App::Db()->fetchAll("SELECT ST_X(sna_location) AS X, ST_Y(sna_location) AS Y
			FROM " . self::SnapshotTable($datasetTable) . "
			JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id
			WHERE cgv_clipping_region_item_id = ? AND MOD(sna_id, $step) = 0", [$itemId]);
		Profiling::EndTimer();
		return $result;
	}

	/** El nivel que reúne varias unidades en una ciudad, si la configuración lo tiene. */
	public function GroupingLevel() : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT cpl_id AS LevelId, cpl_boundary_id AS BoundaryId FROM content_place_level
			WHERE cpl_is_enabled = 1 AND cpl_is_grouping = 1 ORDER BY cpl_order LIMIT 1");
		Profiling::EndTimer();
		return $result;
	}

	public function ItemCaption(int $itemId) : string
	{
		Profiling::BeginTimer();
		$result = (string) App::Db()->fetchScalar("SELECT cli_caption FROM clipping_region_item WHERE cli_id = ?", [$itemId]);
		Profiling::EndTimer();
		return $result;
	}

	private static function SnapshotTable(string $datasetTable) : string
	{
		if (preg_match('/^\w+(\.\w+)?$/', $datasetTable) !== 1)
			throw new \RuntimeException('El nombre de la tabla del dataset no es válido: ' . $datasetTable);
		return $datasetTable . '_snapshot';
	}
}
