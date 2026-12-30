<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Consultas del cálculo de lugares. Los nombres de tabla y de columna salen de la base, nunca del pedido. */
class PlaceCalculationModel
{
	public function EnabledLevels() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpl_id AS Id, cpl_boundary_id AS BoundaryId, cpl_caption AS Caption, cpl_slug AS Slug,
				cpl_is_country AS IsCountry, cpl_is_grouping AS IsGrouping
			FROM content_place_level WHERE cpl_is_enabled = 1 ORDER BY cpl_order, cpl_id");
		Profiling::EndTimer();
		return $result;
	}

	/**
	 * Recortes de la versión vigente de una delimitación: algunas reúnen varios (los barrios, uno por ciudad).
	 * Sin delimitación es el país: el recorte raíz. Si no hay ninguno devuelve el 0, que no coincide con nada.
	 */
	public function RegionIdsOfBoundary(?int $boundaryId) : array
	{
		Profiling::BeginTimer();
		if ($boundaryId === null)
			$ids = App::Db()->fetchAllColumn("SELECT clr_id FROM clipping_region WHERE clr_parent_id IS NULL");
		else
		{
			$ids = App::Db()->fetchAllColumn("SELECT bcr_clipping_region_id FROM boundary_version_clipping_region
				WHERE bcr_boundary_version_id = (SELECT bvr_id FROM boundary_version WHERE bvr_boundary_id = ?
					ORDER BY bvr_caption DESC, bvr_id DESC LIMIT 1)", [$boundaryId]);
		}
		if (count($ids) === 0)
		{
			$result = [0];
			Profiling::EndTimer();
			return $result;
		}
		$result = array_map('intval', $ids);
		Profiling::EndTimer();
		return $result;
	}

	public function ItemsOfRegions(array $regionIds) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cli_id AS Id, cli_parent_id AS ParentId, cli_caption AS Caption
			FROM clipping_region_item WHERE cli_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ") ORDER BY cli_id", $regionIds);
		Profiling::EndTimer();
		return $result;
	}

	public function ItemParents() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cli_id AS Id, cli_parent_id AS ParentId, cli_caption AS Caption FROM clipping_region_item");
		Profiling::EndTimer();
		return $result;
	}

	public function RegisteredPlaces() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpc_clipping_region_item_id AS ItemId, cpc_place_level_id AS LevelId,
				cpc_caption AS Caption FROM content_place");
		Profiling::EndTimer();
		return $result;
	}

	public function CalculatedVersionIds() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT cca_metric_version_id FROM content_calculation
			WHERE cca_kind = 'values' AND cca_status = 'V'");
		Profiling::EndTimer();
		return $result;
	}

	public function SavePlace(int $itemId, int $levelId, string $caption, string $searchText) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("INSERT INTO content_place (cpc_clipping_region_item_id, cpc_place_level_id, cpc_caption, cpc_search_text)
			VALUES (?, ?, ?, ?)
			ON DUPLICATE KEY UPDATE cpc_place_level_id = VALUES(cpc_place_level_id), cpc_caption = VALUES(cpc_caption),
				cpc_search_text = VALUES(cpc_search_text)", [$itemId, $levelId, $caption, $searchText]);
		Profiling::EndTimer();
	}

	/** Quita los lugares de niveles deshabilitados o de ítems que ya no existen. */
	public function DeleteOrphanPlaces() : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE content_place FROM content_place
			JOIN content_place_level ON cpl_id = cpc_place_level_id
			LEFT JOIN clipping_region_item ON cli_id = cpc_clipping_region_item_id
			WHERE cli_id IS NULL OR cpl_is_enabled = 0");
		Profiling::EndTimer();
	}

	/** Quita los lugares del nivel que quedaron fuera de la versión vigente de su delimitación. */
	public function DeletePlacesOutside(int $levelId, array $regionIds) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE content_place FROM content_place
			JOIN clipping_region_item ON cli_id = cpc_clipping_region_item_id
			WHERE cpc_place_level_id = ? AND cli_clipping_region_id NOT IN (" . PlaceModel::Marks($regionIds) . ")",
			array_merge([$levelId], $regionIds));
		Profiling::EndTimer();
	}

	/** Niveles que se desagregan en este y pueden contener a sus lugares, del más específico al más general. */
	public function ContainerLevelIds(int $childLevelId) : array
	{
		Profiling::BeginTimer();
		$ids = App::Db()->fetchAllColumn("SELECT cpl_id FROM content_place_level_child
			JOIN content_place_level ON cpl_id = cph_place_level_id
			WHERE cph_child_place_level_id = ? AND cpl_is_enabled = 1 AND cpl_is_country = 0 AND cpl_is_grouping = 0
			ORDER BY cpl_order DESC", [$childLevelId]);
		$result = array_map('intval', $ids);
		Profiling::EndTimer();
		return $result;
	}

	/** Fuentes confirmadas y comparables, con la tabla y la edición a la que pertenecen. */
	public function ConfirmedSources() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cms_measure_category_id AS CategoryId, cme_id AS MeasureId, cme_key AS MeasureKey,
				cme_kind AS Kind, mvr_caption AS Edition, cms_metric_version_id AS VersionId, cms_metric_version_level_id AS LevelId,
				cms_variable_id AS VariableId, cms_factor AS Factor, cms_is_complement AS IsComplement, cms_value_label_id AS ValueLabelId,
				dat_table AS DatasetTable, dat_type AS DatasetType
			FROM content_measure_category_source
			JOIN content_measure_category ON cmc_id = cms_measure_category_id
			JOIN content_measure ON cme_id = cmc_measure_id
			JOIN metric_version ON mvr_id = cms_metric_version_id
			JOIN metric_version_level ON mvl_id = cms_metric_version_level_id
			JOIN dataset ON dat_id = mvl_dataset_id
			JOIN variable ON mvv_id = cms_variable_id AND mvv_metric_version_level_id = mvl_id
			WHERE cms_status = 'C' AND cms_is_excluded = 0
			ORDER BY cme_order, cme_id, cmc_order, mvr_caption");
		Profiling::EndTimer();
		return $result;
	}

	/**
	 * Suma, en una sola lectura del dataset, los datos de varios grupos para todos los ítems de unos recortes.
	 * Sin recortes se suma el dataset completo (total del país). Cada fila trae, por cada grupo n: Value_n,
	 * Total_n, Elements_n, Area_n y Population_n. Con Elements_n en 0 el ítem no tiene ese dato.
	 */
	public function Aggregate(string $datasetTable, array $groups, ?array $regionIds) : array
	{
		Profiling::BeginTimer();
		$table = $this->SnapshotTable($datasetTable);
		if ($regionIds === null)
		{
			$columns = $this->AggregateColumns($groups, 'sna_area_m2', 'NULL');
			$result = App::Db()->fetchAll("SELECT 0 AS ItemId, $columns FROM $table");
			Profiling::EndTimer();
			return $result;
		}
		$columns = $this->AggregateColumns($groups, 'cgv_area_m2', 'cgv_population');
		$result = App::Db()->fetchAll("SELECT cgv_clipping_region_item_id AS ItemId, $columns
			FROM $table
			JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id
			WHERE cgv_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ")
			GROUP BY cgv_clipping_region_item_id", $regionIds);
		Profiling::EndTimer();
		return $result;
	}

	private function AggregateColumns(array $groups, string $areaColumn, string $populationColumn) : string
	{
		$columns = [];
		foreach ($groups as $position => $group)
		{
			$values = [];
			foreach ($group['Terms'] as $term)
				$values[] = intval($term['Factor']) . " * IFNULL(sna_" . intval($term['VariableId']) . "_value, 0)";
			$total = "sna_" . intval($group['Terms'][0]['VariableId']) . "_total";
			$present = "$total IS NOT NULL" . $this->ValueLabelFilter($group['Terms'][0]);
			$columns[] = "SUM(IF($present, " . implode(' + ', $values) . ", NULL)) AS Value_$position";
			$columns[] = "SUM(IF($present, $total, NULL)) AS Total_$position";
			$columns[] = "SUM($present) AS Elements_$position";
			$columns[] = "SUM(IF($present, $areaColumn, NULL)) AS Area_$position";
			$columns[] = "SUM(IF($present, $populationColumn, NULL)) AS Population_$position";
		}
		return implode(', ', $columns);
	}

	private function ValueLabelFilter(array $term) : string
	{
		if (!isset($term['ValueLabelId']))
			return '';
		return ' AND sna_' . intval($term['VariableId']) . '_value_label_id = ' . intval($term['ValueLabelId']);
	}

	private function SnapshotTable(string $datasetTable) : string
	{
		if (preg_match('/^\w+(\.\w+)?$/', $datasetTable) !== 1)
			throw new \RuntimeException('El nombre de la tabla del dataset no es válido: ' . $datasetTable);
		return $datasetTable . '_snapshot';
	}

	/**
	 * Deja en dos temporales las filas que leen SharedPopulation e ItemPopulations. Sin geografías superiores
	 * (cgv_level < 1), que repiten cada provincia en todos sus ítems. Dos: MySQL 5.7 no cruza una temporal consigo misma.
	 */
	public function CreatePopulationTables() : void
	{
		Profiling::BeginTimer();
		$regionIds = [0];
		foreach ($this->EnabledLevels() as $level)
		{
			if (intval($level['IsCountry']) === 0)
				$regionIds = array_merge($regionIds, $this->RegionIdsOfBoundary($level['BoundaryId']));
		}
		App::Db()->execute("DROP TEMPORARY TABLE IF EXISTS tmp_content_container, tmp_content_member");
		App::Db()->execute("CREATE TEMPORARY TABLE tmp_content_container (KEY (region_id), KEY (geography_item_id)) ENGINE=MyISAM
			SELECT cgv_clipping_region_id AS region_id, cgv_clipping_region_item_id AS item_id,
				cgv_geography_item_id AS geography_item_id, cgv_geography_id AS geography_id, cgv_population AS population
			FROM snapshot_clipping_region_item_geography_item
			WHERE cgv_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ") AND cgv_level >= 1", $regionIds);
		App::Db()->execute("CREATE TEMPORARY TABLE tmp_content_member (KEY (region_id), KEY (geography_item_id, region_id))
			ENGINE=MyISAM SELECT * FROM tmp_content_container");
		Profiling::EndTimer();
	}

	/**
	 * Población que comparten los ítems de unos recortes con los de otros. Cada censo es una geografía
	 * distinta: se toma la mayor de ellas, sin sumarlas.
	 */
	public function SharedPopulation(array $containerRegionIds, array $memberRegionIds) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT GroupItemId, MemberItemId, MAX(Shared) AS Shared FROM (
				SELECT container.item_id AS GroupItemId, member.item_id AS MemberItemId,
					member.geography_id, SUM(member.population) AS Shared
				FROM tmp_content_container AS container
				JOIN tmp_content_member AS member ON member.geography_item_id = container.geography_item_id
				WHERE container.region_id IN (" . PlaceModel::Marks($containerRegionIds) . ")
					AND member.region_id IN (" . PlaceModel::Marks($memberRegionIds) . ")
				GROUP BY container.item_id, member.item_id, member.geography_id) AS by_geography
			GROUP BY GroupItemId, MemberItemId", array_merge($containerRegionIds, $memberRegionIds));
		Profiling::EndTimer();
		return $result;
	}

	/** Población total de cada ítem según las geografías asignadas, sin mezclar geografías distintas. */
	public function ItemPopulations(array $regionIds) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT ItemId, MAX(Population) AS Population FROM (
				SELECT item_id AS ItemId, geography_id, SUM(population) AS Population
				FROM tmp_content_member
				WHERE region_id IN (" . PlaceModel::Marks($regionIds) . ")
				GROUP BY item_id, geography_id) AS by_geography
			GROUP BY ItemId", $regionIds);
		Profiling::EndTimer();
		return $result;
	}
}
