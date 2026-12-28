<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Lecturas de los lugares publicados que usan las videografías. */
class VideographyPlaceModel
{
	/** Todos los lugares con su nivel y su contenedor: son pocos miles y se consultan de a muchos. */
	public function AllPlaces() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpc_id AS Id, cpc_clipping_region_item_id AS ItemId, cpc_place_level_id AS LevelId,
				cpl_slug AS LevelSlug, cpl_is_country AS IsCountry, cpc_parent_place_id AS ParentId, cpc_caption AS Caption,
				cpc_population AS Population, cli_code AS Code, cli_area_m2 AS Area, cli_clipping_region_id AS RegionId
			FROM content_place
			JOIN content_place_level ON cpl_id = cpc_place_level_id
			JOIN clipping_region_item ON cli_id = cpc_clipping_region_item_id
			ORDER BY cpc_id");
		Profiling::EndTimer();
		return $result;
	}

	public function LevelIds() : array
	{
		Profiling::BeginTimer();
		$result = array_map('intval', App::Db()->fetchAllColumn("SELECT cpl_id FROM content_place_level
			WHERE cpl_is_enabled = 1 AND cpl_is_country = 0 AND cpl_is_grouping = 0 ORDER BY cpl_order"));
		Profiling::EndTimer();
		return $result;
	}

	public function LargestItems(int $levelId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = array_map('intval', App::Db()->fetchAllColumn("SELECT cpc_clipping_region_item_id FROM content_place
			WHERE cpc_place_level_id = ? AND cpc_has_page = 1 ORDER BY cpc_population DESC, cpc_id LIMIT " . $limit, [$levelId]));
		Profiling::EndTimer();
		return $result;
	}

	/** Los vecinos, en el orden calculado, y después el lugar que lo contiene. */
	public function NearbyItems(int $itemId) : array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc("SELECT place.cpc_neighbors AS Neighbors, parent.cpc_clipping_region_item_id AS ParentItemId
			FROM content_place AS place
			LEFT JOIN content_place AS parent ON parent.cpc_id = place.cpc_parent_place_id
			WHERE place.cpc_clipping_region_item_id = ?", [$itemId]);
		if (!$row)
		{
			Profiling::EndTimer();
			return [];
		}
		$items = [];
		if ($row['Neighbors'] !== null && $row['Neighbors'] !== '')
			$items = array_map('intval', json_decode($row['Neighbors'], true, 512, JSON_THROW_ON_ERROR));
		if ($row['ParentItemId'] !== null)
			$items[] = intval($row['ParentItemId']);
		Profiling::EndTimer();
		return $items;
	}

	/** Lugares contenidos en uno, de los más poblados a los menos. */
	public function ChildItems(int $itemId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = array_map('intval', App::Db()->fetchAllColumn("SELECT child.cpc_clipping_region_item_id
			FROM content_place AS parent JOIN content_place AS child ON child.cpc_parent_place_id = parent.cpc_id
			WHERE parent.cpc_clipping_region_item_id = ? AND child.cpc_has_page = 1
			ORDER BY child.cpc_population DESC, child.cpc_id LIMIT " . $limit, [$itemId]));
		Profiling::EndTimer();
		return $result;
	}

	public function TopicKeyOfMetricGroup(int $metricGroupId) : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT vto_key FROM content_videography_topic
			WHERE vto_metric_group_id = ? AND vto_is_enabled = 1 ORDER BY vto_order LIMIT 1", [$metricGroupId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Members() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpm_place_id AS PlaceId, cpm_member_place_id AS MemberId
			FROM content_place_member ORDER BY cpm_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Values(array $placeIds, array $categoryIds) : array
	{
		Profiling::BeginTimer();
		if (count($placeIds) === 0 || count($categoryIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cpv_place_id AS PlaceId, cpv_measure_category_id AS CategoryId, ced_edition AS Edition,
				cpv_value AS Value, cpv_total AS Total
			FROM content_place_value FORCE INDEX (cpv_place_value_unique)
			JOIN content_edition ON ced_id = cpv_edition_id
			WHERE cpv_place_id IN (" . PlaceModel::Marks($placeIds) . ")
				AND cpv_measure_category_id IN (" . PlaceModel::Marks($categoryIds) . ")
			ORDER BY ced_date", array_merge($placeIds, $categoryIds));
		Profiling::EndTimer();
		return $result;
	}

	/** Categorías de las medidas de conteo y de las de población y hogares. */
	public function Categories() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cmc_id AS Id, cme_key AS MeasureKey, cme_kind AS Kind, cmc_caption AS Caption
			FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id");
		Profiling::EndTimer();
		return $result;
	}

	/** Ediciones que tienen datos de una medida, de la más antigua a la más reciente. */
	public function EditionsOfMeasure(string $measureKey) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT ced_edition AS Edition, ced_date AS Date FROM content_edition
			WHERE ced_id IN (SELECT DISTINCT cpv_edition_id FROM content_place_value
				JOIN content_measure_category ON cmc_id = cpv_measure_category_id
				JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = ?)
			ORDER BY ced_date", [$measureKey]);
		Profiling::EndTimer();
		return $result;
	}

	public function SourceInstitution(string $measureKey, string $edition) : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT ins_caption FROM content_measure_category_source
			JOIN content_measure_category ON cmc_id = cms_measure_category_id
			JOIN content_measure ON cme_id = cmc_measure_id
			JOIN metric_version ON mvr_id = cms_metric_version_id
			JOIN work ON wrk_id = mvr_work_id
			JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			JOIN institution ON ins_id = min_institution_id
			WHERE cme_key = ? AND mvr_caption = ? AND cms_status = 'C' AND cms_is_excluded = 0
			ORDER BY min_order LIMIT 1", [$measureKey, $edition]);
		Profiling::EndTimer();
		return $result;
	}

	public function ComparableFlags(array $placeIds) : array
	{
		return (new PlaceModel())->ComparableFlags($placeIds);
	}

	public function ExtraData(array $placeIds) : array
	{
		Profiling::BeginTimer();
		if (count($placeIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cvd_place_id AS PlaceId, cvd_data AS Data FROM content_place_videography_data
			WHERE cvd_place_id IN (" . PlaceModel::Marks($placeIds) . ")", $placeIds);
		Profiling::EndTimer();
		return $result;
	}

	public function SaveExtraData(int $placeId, string $data) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("INSERT INTO content_place_videography_data (cvd_place_id, cvd_data) VALUES (?, ?)
			ON DUPLICATE KEY UPDATE cvd_data = VALUES(cvd_data)", [$placeId, $data]);
		Profiling::EndTimer();
	}

	public function Geometry(int $itemId, string $column) : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT ST_AsText(" . $this->GeometryColumn($column) . ")
			FROM clipping_region_item WHERE cli_id = ?", [$itemId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Geometries(array $itemIds, string $column) : array
	{
		Profiling::BeginTimer();
		if (count($itemIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cli_id AS ItemId, ST_AsText(" . $this->GeometryColumn($column) . ") AS Wkt
			FROM clipping_region_item WHERE cli_id IN (" . PlaceModel::Marks($itemIds) . ")", $itemIds);
		Profiling::EndTimer();
		return $result;
	}

	private function GeometryColumn(string $column) : string
	{
		if ($column === 'r1')
			return 'cli_geometry_r1';
		return 'cli_geometry_r3';
	}

	public function Centroids(array $itemIds) : array
	{
		Profiling::BeginTimer();
		if (count($itemIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cli_id AS ItemId, ST_X(cli_centroid) AS X, ST_Y(cli_centroid) AS Y
			FROM clipping_region_item WHERE cli_id IN (" . PlaceModel::Marks($itemIds) . ")", $itemIds);
		Profiling::EndTimer();
		return $result;
	}

	/** Ubicaciones de un dataset de puntos dentro de un ítem. $datasetTable proviene del catálogo, no del pedido. */
	public function Points(string $snapshotTable, array $term, int $regionId, int $itemId) : array
	{
		Profiling::BeginTimer();
		$filter = '';
		if ($term['ValueLabelId'] !== null)
			$filter = ' AND sna_' . intval($term['VariableId']) . '_value_label_id = ' . intval($term['ValueLabelId']);
		$result = App::Db()->fetchAll("SELECT ST_X(sna_location) AS X, ST_Y(sna_location) AS Y
			FROM $snapshotTable
			JOIN snapshot_clipping_region_item_geography_item ON cgv_geography_item_id = sna_geography_item_id
			WHERE cgv_clipping_region_id = ? AND cgv_clipping_region_item_id = ?$filter
			ORDER BY sna_geography_item_id", [$regionId, $itemId]);
		Profiling::EndTimer();
		return $result;
	}
}
