<?php

namespace helena\db\content;

use helena\classes\App;

/** Consultas del cálculo de lugares. Los nombres de tabla y de columna salen de la base, nunca del pedido. */
class PlaceCalculationModel
{
	public function EnabledLevels() : array
	{
		return App::Db()->fetchAll("SELECT cpl_id AS Id, cpl_boundary_id AS BoundaryId, cpl_caption AS Caption, cpl_slug AS Slug,
				cpl_is_country AS IsCountry, cpl_is_grouping AS IsGrouping
			FROM content_place_level WHERE cpl_is_enabled = 1 ORDER BY cpl_order, cpl_id");
	}

	/**
	 * Recortes de la versión vigente de una delimitación: algunas reúnen varios (los barrios, uno por ciudad).
	 * Sin delimitación es el país: el recorte raíz. Si no hay ninguno devuelve el 0, que no coincide con nada.
	 */
	public function RegionIdsOfBoundary(?int $boundaryId) : array
	{
		if ($boundaryId === null)
			$ids = App::Db()->fetchAllColumn("SELECT clr_id FROM clipping_region WHERE clr_parent_id IS NULL");
		else
		{
			$ids = App::Db()->fetchAllColumn("SELECT bcr_clipping_region_id FROM boundary_version_clipping_region
				WHERE bcr_boundary_version_id = (SELECT bvr_id FROM boundary_version WHERE bvr_boundary_id = ?
					ORDER BY bvr_caption DESC, bvr_id DESC LIMIT 1)", [$boundaryId]);
		}
		if (count($ids) === 0)
			return [0];
		return array_map('intval', $ids);
	}

	public function ItemsOfRegions(array $regionIds) : array
	{
		return App::Db()->fetchAll("SELECT cli_id AS Id, cli_parent_id AS ParentId, cli_caption AS Caption
			FROM clipping_region_item WHERE cli_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ") ORDER BY cli_id", $regionIds);
	}

	public function ItemParents() : array
	{
		return App::Db()->fetchAll("SELECT cli_id AS Id, cli_parent_id AS ParentId, cli_caption AS Caption FROM clipping_region_item");
	}

	public function SavePlace(int $itemId, int $levelId, string $caption, string $searchText) : void
	{
		App::Db()->execute("INSERT INTO content_place (cpc_clipping_region_item_id, cpc_place_level_id, cpc_caption, cpc_search_text)
			VALUES (?, ?, ?, ?)
			ON DUPLICATE KEY UPDATE cpc_place_level_id = VALUES(cpc_place_level_id), cpc_caption = VALUES(cpc_caption),
				cpc_search_text = VALUES(cpc_search_text)", [$itemId, $levelId, $caption, $searchText]);
	}

	/** Quita los lugares de niveles deshabilitados o de ítems que ya no existen. */
	public function DeleteOrphanPlaces() : void
	{
		App::Db()->execute("DELETE content_place FROM content_place
			JOIN content_place_level ON cpl_id = cpc_place_level_id
			LEFT JOIN clipping_region_item ON cli_id = cpc_clipping_region_item_id
			WHERE cli_id IS NULL OR cpl_is_enabled = 0");
	}

	/** Quita los lugares del nivel que quedaron fuera de la versión vigente de su delimitación. */
	public function DeletePlacesOutside(int $levelId, array $regionIds) : void
	{
		App::Db()->execute("DELETE content_place FROM content_place
			JOIN clipping_region_item ON cli_id = cpc_clipping_region_item_id
			WHERE cpc_place_level_id = ? AND cli_clipping_region_id NOT IN (" . PlaceModel::Marks($regionIds) . ")",
			array_merge([$levelId], $regionIds));
	}

	/** Niveles que se desagregan en este y pueden contener a sus lugares, del más específico al más general. */
	public function ContainerLevelIds(int $childLevelId) : array
	{
		$ids = App::Db()->fetchAllColumn("SELECT cpl_id FROM content_place_level_child
			JOIN content_place_level ON cpl_id = cph_place_level_id
			WHERE cph_child_place_level_id = ? AND cpl_is_enabled = 1 AND cpl_is_country = 0 AND cpl_is_grouping = 0
			ORDER BY cpl_order DESC", [$childLevelId]);
		return array_map('intval', $ids);
	}

	/** Fuentes confirmadas y comparables, con la tabla y la edición a la que pertenecen. */
	public function ConfirmedSources() : array
	{
		return App::Db()->fetchAll("SELECT cms_measure_category_id AS CategoryId, cme_id AS MeasureId, cme_key AS MeasureKey,
				cme_kind AS Kind, mvr_caption AS Edition, cms_metric_version_id AS VersionId, cms_metric_version_level_id AS LevelId,
				cms_variable_id AS VariableId, cms_factor AS Factor, cms_is_complement AS IsComplement,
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
	}

	/**
	 * Suma las variables de un dataset para todos los ítems de un recorte a la vez.
	 * Sin recorte se suma el dataset completo: es el total del país.
	 */
	public function Aggregate(string $datasetTable, array $terms, ?array $regionIds) : array
	{
		$values = [];
		$first = intval($terms[0]['VariableId']);
		foreach ($terms as $term)
		{
			$values[] = intval($term['Factor']) . " * IFNULL(sna_" . intval($term['VariableId']) . "_value, 0)";
		}
		$select = "SUM(" . implode(' + ', $values) . ") AS Value, SUM(sna_{$first}_total) AS Total, COUNT(*) AS Elements";
		$table = $this->SnapshotTable($datasetTable);

		if ($regionIds === null)
		{
			return App::Db()->fetchAll("SELECT 0 AS ItemId, $select, SUM(sna_area_m2) AS Area, NULL AS Population
				FROM $table WHERE sna_{$first}_total IS NOT NULL HAVING COUNT(*) > 0");
		}
		return App::Db()->fetchAll("SELECT cgv_clipping_region_item_id AS ItemId, $select, SUM(cgv_area_m2) AS Area,
				SUM(cgv_population) AS Population
			FROM $table
			JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id
			WHERE cgv_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ") AND sna_{$first}_total IS NOT NULL
			GROUP BY cgv_clipping_region_item_id", $regionIds);
	}

	private function SnapshotTable(string $datasetTable) : string
	{
		if (preg_match('/^\w+(\.\w+)?$/', $datasetTable) !== 1)
			throw new \RuntimeException('El nombre de la tabla del dataset no es válido: ' . $datasetTable);
		return $datasetTable . '_snapshot';
	}

	/**
	 * Población que comparten los ítems de unos recortes con los de otros. Cada censo es una geografía
	 * distinta: se toma la mayor de ellas, sin sumarlas.
	 */
	public function SharedPopulation(array $containerRegionIds, array $memberRegionIds) : array
	{
		return App::Db()->fetchAll("SELECT GroupItemId, MemberItemId, MAX(Shared) AS Shared FROM (
				SELECT container.cgv_clipping_region_item_id AS GroupItemId, member.cgv_clipping_region_item_id AS MemberItemId,
					member.cgv_geography_id, SUM(member.cgv_population) AS Shared
				FROM snapshot_clipping_region_item_geography_item AS container
				JOIN snapshot_clipping_region_item_geography_item AS member
					ON member.cgv_geography_item_id = container.cgv_geography_item_id
				WHERE container.cgv_clipping_region_id IN (" . PlaceModel::Marks($containerRegionIds) . ")
					AND member.cgv_clipping_region_id IN (" . PlaceModel::Marks($memberRegionIds) . ")
				GROUP BY container.cgv_clipping_region_item_id, member.cgv_clipping_region_item_id, member.cgv_geography_id) AS by_geography
			GROUP BY GroupItemId, MemberItemId", array_merge($containerRegionIds, $memberRegionIds));
	}

	/** Población total de cada ítem según las geografías asignadas, sin mezclar geografías distintas. */
	public function ItemPopulations(array $regionIds) : array
	{
		return App::Db()->fetchAll("SELECT ItemId, MAX(Population) AS Population FROM (
				SELECT cgv_clipping_region_item_id AS ItemId, cgv_geography_id, SUM(cgv_population) AS Population
				FROM snapshot_clipping_region_item_geography_item
				WHERE cgv_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ")
				GROUP BY cgv_clipping_region_item_id, cgv_geography_id) AS by_geography
			GROUP BY ItemId", $regionIds);
	}
}
