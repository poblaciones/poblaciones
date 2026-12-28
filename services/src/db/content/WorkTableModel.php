<?php

namespace helena\db\content;

use helena\classes\App;
use helena\services\backoffice\publish\snapshots\SnapshotByDatasetModel;
use minga\framework\Profiling;

/**
 * Valores de una variable para todos los ítems de un recorte a la vez. Usa las tablas y
 * condiciones del resumen del visor. Los nombres de tabla y columna salen de la base.
 */
class WorkTableModel
{
	private const COVERAGE_JOIN = 'JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id';

	/**
	 * Sin recortes devuelve una sola fila con el total del dataset.
	 * @param ?array $itemIds limita a estos ítems de los recortes
	 */
	public function Aggregate(string $datasetTable, int $variableId, ?int $partition, ?array $regionIds, bool $byCategory,
		?array $itemIds = null) : array
	{
		Profiling::BeginTimer();
		$column = 'sna_' . intval($variableId);
		$select = ["SUM(IFNULL({$column}_value, 0)) AS Value", "SUM({$column}_total) AS Total", "COUNT(*) AS Elements",
			"AVG({$column}_value) AS Mean"];
		$conditions = ["{$column}_total IS NOT NULL"];
		$groups = [];
		$params = [];
		$join = '';
		if ($regionIds !== null)
		{
			$select[] = 'cgv_clipping_region_item_id AS ItemId';
			$groups[] = 'cgv_clipping_region_item_id';
			$join = self::COVERAGE_JOIN;
			$conditions[] = 'cgv_clipping_region_id IN (' . PlaceModel::Marks($regionIds) . ')';
			$params = array_merge($params, $regionIds);
			if ($itemIds !== null)
			{
				$conditions[] = 'cgv_clipping_region_item_id IN (' . PlaceModel::Marks($itemIds) . ')';
				$params = array_merge($params, $itemIds);
			}
		}
		if ($byCategory)
		{
			$select[] = "{$column}_value_label_id AS ValueId";
			$groups[] = "{$column}_value_label_id";
		}
		if ($partition !== null)
			$conditions[] = 'sna_partition = ' . intval($partition);

		$sql = "SELECT " . implode(', ', $select) . " FROM " . SnapshotByDatasetModel::SnapshotTable($datasetTable)
			. " $join WHERE " . implode(' AND ', $conditions);
		if (count($groups) > 0)
			$sql .= " GROUP BY " . implode(', ', $groups);
		$rows = App::Db()->fetchAll($sql, $params);
		Profiling::EndTimer();
		return $rows;
	}

	/** El nivel de lugar con que se desagregan las cartografías: el primero que no es el país ni reúne. */
	public function TableLevel() : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT cpl_id AS LevelId, cpl_slug AS Slug, cpl_caption AS Caption,
				cpl_caption_plural AS CaptionPlural, cpl_boundary_id AS BoundaryId
			FROM content_place_level WHERE cpl_is_enabled = 1 AND cpl_is_country = 0 AND cpl_is_grouping = 0
			ORDER BY cpl_order LIMIT 1");
		Profiling::EndTimer();
		return $result;
	}

	public function ItemsOfLevel(int $levelId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpc_clipping_region_item_id AS Id, cpc_caption AS Caption FROM content_place
			WHERE cpc_place_level_id = ? AND cpc_has_page = 1 ORDER BY cpc_caption", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}
}
