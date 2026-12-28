<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Lecturas de los lugares ya calculados. Los ids de lugar son internos; hacia afuera se usa el del ítem de recorte. */
class PlaceModel
{
	private const PLACE_SQL = "SELECT cpc_id AS PlaceId, cpc_clipping_region_item_id AS Id, cpc_caption AS Caption,
			cpc_parent_place_id AS ParentPlaceId, cpc_population AS Population, cpl_id AS LevelId, cpl_slug AS LevelSlug,
			cpl_caption AS LevelCaption, cpl_caption_plural AS LevelCaptionPlural, cpl_is_country AS IsCountry,
			cpl_is_grouping AS IsGrouping, cpl_order AS LevelOrder, cpc_has_page AS HasPage
		FROM content_place JOIN content_place_level ON cpl_id = cpc_place_level_id AND cpl_is_enabled = 1";

	public function FindByItem(int $itemId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc(self::PLACE_SQL . " WHERE cpc_clipping_region_item_id = ? AND cpc_has_page = 1", [$itemId]);
		Profiling::EndTimer();
		return $result;
	}

	public function FindByIds(array $placeIds) : array
	{
		Profiling::BeginTimer();
		if (count($placeIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll(self::PLACE_SQL . " WHERE cpc_has_page = 1 AND cpc_id IN (" . self::Marks($placeIds) . ")",
			array_values($placeIds));
		Profiling::EndTimer();
		return $result;
	}

	/** Lugares cuyo nombre o el de sus contenedores contiene el comienzo de cada palabra. */
	public function SearchByWords(array $words) : array
	{
		Profiling::BeginTimer();
		$conditions = [];
		$params = [];
		foreach ($words as $word)
		{
			$conditions[] = "CONCAT(' ', cpc_search_text) LIKE ?";
			$params[] = '% ' . addcslashes($word, '%_\\') . '%';
		}
		// El nombre propio tiene que coincidir con alguna palabra: «mendoza» no trae todo lo que hay en Mendoza.
		$own = [];
		foreach ($words as $word)
		{
			$own[] = "cpc_caption LIKE ?";
			$params[] = '%' . addcslashes($word, '%_\\') . '%';
		}
		$result = App::Db()->fetchAll(self::PLACE_SQL . " WHERE cpc_has_page = 1 AND " . implode(' AND ', $conditions)
			. " AND (" . implode(' OR ', $own) . ") ORDER BY cpl_order, cpc_population DESC LIMIT 300", $params);
		Profiling::EndTimer();
		return $result;
	}

	/** Regiones que reúnen al lugar. */
	public function GroupingsOf(int $placeId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll(self::PLACE_SQL . " JOIN content_place_member ON cpm_place_id = cpc_id
			WHERE cpm_member_place_id = ? AND cpc_has_page = 1", [$placeId]);
		Profiling::EndTimer();
		return $result;
	}

	public function MembersOf(int $placeId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll(self::PLACE_SQL . " JOIN content_place_member ON cpm_member_place_id = cpc_id
			WHERE cpm_place_id = ? AND cpc_has_page = 1", [$placeId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Todos los lugares con ficha contenidos en otros, en cualquier nivel. */
	public function DescendantsOf(array $placeIds) : array
	{
		Profiling::BeginTimer();
		$descendants = [];
		$pending = $placeIds;
		while (count($pending) > 0)
		{
			$children = App::Db()->fetchAll(self::PLACE_SQL . " WHERE cpc_has_page = 1 AND cpc_parent_place_id IN ("
				. self::Marks($pending) . ")", array_values($pending));
			$pending = [];
			foreach ($children as $child)
			{
				$descendants[] = $child;
				$pending[] = $child['PlaceId'];
			}
		}
		Profiling::EndTimer();
		return $descendants;
	}

	public function ByLevel(int $levelId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll(self::PLACE_SQL . " WHERE cpc_has_page = 1 AND cpc_place_level_id = ?", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Cuáles de estos lugares tienen adentro, directamente, alguno de los niveles indicados. */
	public function ParentsWithChildren(array $placeIds, array $levelIds) : array
	{
		Profiling::BeginTimer();
		$parents = [];
		if (count($placeIds) > 0 && count($levelIds) > 0)
		{
			$parents = App::Db()->fetchAllColumn("SELECT DISTINCT cpc_parent_place_id FROM content_place
				WHERE cpc_has_page = 1 AND cpc_parent_place_id IN (" . self::Marks($placeIds) . ")
				AND cpc_place_level_id IN (" . self::Marks($levelIds) . ")", array_merge($placeIds, $levelIds));
		}
		$result = array_map('intval', $parents);
		Profiling::EndTimer();
		return $result;
	}

	/** Cantidad de lugares con ficha de cada nivel en todo el país. */
	public function CountByLevel() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpl_id AS LevelId, COUNT(*) AS Total FROM content_place
			JOIN content_place_level ON cpl_id = cpc_place_level_id AND cpl_is_enabled = 1
			WHERE cpc_has_page = 1 AND cpl_is_country = 0 GROUP BY cpl_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Levels() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpl_id AS LevelId, cpl_slug AS LevelSlug, cpl_caption AS LevelCaption,
				cpl_caption_plural AS LevelCaptionPlural, cpl_is_country AS IsCountry, cpl_is_grouping AS IsGrouping,
				cpl_order AS LevelOrder, cpl_boundary_id AS BoundaryId
			FROM content_place_level WHERE cpl_is_enabled = 1 ORDER BY cpl_order");
		Profiling::EndTimer();
		return $result;
	}

	/** En qué niveles se desagrega cada uno, en orden de preferencia. */
	public function ChildLevels() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cph_place_level_id AS LevelId, cph_child_place_level_id AS ChildLevelId
			FROM content_place_level_child ORDER BY cph_place_level_id, cph_order");
		Profiling::EndTimer();
		return $result;
	}

	public function Exceptions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpx_place_level_id AS LevelId, cpx_clipping_region_item_id AS ItemId,
				cpx_caption AS Caption, cpx_caption_plural AS CaptionPlural
			FROM content_place_level_exception WHERE cpx_caption IS NOT NULL");
		Profiling::EndTimer();
		return $result;
	}

	public function Silhouette(int $placeId) : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalar("SELECT cpc_outline FROM content_place WHERE cpc_id = ?", [$placeId]);
		Profiling::EndTimer();
		return $result;
	}

	public function CaptionsByItem(array $itemIds) : array
	{
		Profiling::BeginTimer();
		if (count($itemIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cpc_clipping_region_item_id AS Id, cpc_caption AS Caption FROM content_place
			WHERE cpc_has_page = 1 AND cpc_clipping_region_item_id IN (" . self::Marks($itemIds) . ")", array_values($itemIds));
		Profiling::EndTimer();
		return $result;
	}

	public function Values(array $placeIds) : array
	{
		if (count($placeIds) === 0)
			return [];
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cpv_place_id AS PlaceId, cpv_measure_category_id AS CategoryId,
				ced_edition AS Edition, cpv_value AS Value, cpv_total AS Total
			FROM content_place_value FORCE INDEX (cpv_place_value_unique)
			JOIN content_edition ON ced_id = cpv_edition_id
			WHERE cpv_place_id IN (" . self::Marks($placeIds) . ")", array_values($placeIds));
		Profiling::EndTimer();
		return $rows;
	}

	public function Measures() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cme_id AS Id, cme_key AS `Key`, cme_caption AS Caption, cme_unit AS Unit,
				cme_kind AS Kind, cme_chart AS Chart, cme_metric_id AS MetricId, cme_ratio_measure_id AS RatioMeasureId,
				lgr_palette AS Palette
			FROM content_measure LEFT JOIN metric_group ON lgr_id = cme_metric_group_id ORDER BY cme_order, cme_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Categories() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cmc_id AS Id, cmc_measure_id AS MeasureId, cmc_caption AS Caption,
				cmc_table_caption AS TableCaption, cmc_search_caption AS SearchCaption
			FROM content_measure_category ORDER BY cmc_order, cmc_id");
		Profiling::EndTimer();
		return $result;
	}

	/** Ediciones de la medida de referencia que tienen datos, de la más reciente a la más antigua. */
	public function ReferenceEditions(string $referenceKey) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT ced_edition AS Edition, ced_caption AS Caption, ced_note AS Note, ced_date AS Date
			FROM content_edition WHERE ced_id IN (SELECT DISTINCT cpv_edition_id FROM content_place_value
				JOIN content_measure_category ON cmc_id = cpv_measure_category_id
				JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = ?)
			ORDER BY ced_date DESC", [$referenceKey]);
		Profiling::EndTimer();
		return $result;
	}

	public function Editions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT ced_edition AS Edition, ced_date AS Date FROM content_edition ORDER BY ced_date");
		Profiling::EndTimer();
		return $result;
	}

	public function IsComparable(int $placeId, string $edition) : bool
	{
		Profiling::BeginTimer();
		$flag = App::Db()->fetchScalarIntNullable("SELECT cpe_is_comparable FROM content_place_edition
			JOIN content_edition ON ced_id = cpe_edition_id WHERE cpe_place_id = ? AND ced_edition = ?", [$placeId, $edition]);
		$result = $flag !== 0;
		Profiling::EndTimer();
		return $result;
	}

	/** @return array [lugar][edición] => si es comparable con la más reciente */
	public function ComparableFlags(array $placeIds) : array
	{
		Profiling::BeginTimer();
		if (count($placeIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$rows = App::Db()->fetchAll("SELECT cpe_place_id AS PlaceId, ced_edition AS Edition, cpe_is_comparable AS IsComparable
			FROM content_place_edition JOIN content_edition ON ced_id = cpe_edition_id
			WHERE cpe_place_id IN (" . self::Marks($placeIds) . ")", array_values($placeIds));
		$flags = [];
		foreach ($rows as $row)
			$flags[$row['PlaceId']][$row['Edition']] = intval($row['IsComparable']) === 1;
		Profiling::EndTimer();
		return $flags;
	}

	/** Cartografías de las que salen los datos mostrados. Cada pedido es [categoría, edición]. */
	public function SourceWorks(array $categoryEditions) : array
	{
		Profiling::BeginTimer();
		if (count($categoryEditions) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$conditions = [];
		$params = [];
		foreach ($categoryEditions as $pair)
		{
			$conditions[] = "(cms_measure_category_id = ? AND mvr_caption = ?)";
			$params[] = $pair[0];
			$params[] = $pair[1];
		}
		$result = App::Db()->fetchAll("SELECT DISTINCT wrk_id AS Id, met_title AS Caption, met_authors AS Authors,
				met_publication_date AS PublicationDate
			FROM content_measure_category_source
			JOIN metric_version ON mvr_id = cms_metric_version_id
			JOIN work ON wrk_id = mvr_work_id
			JOIN metadata ON met_id = wrk_metadata_id
			WHERE cms_status = 'C' AND cms_is_excluded = 0 AND (" . implode(' OR ', $conditions) . ")
			ORDER BY met_title", $params);
		Profiling::EndTimer();
		return $result;
	}

	public static function Marks(array $values) : string
	{
		return implode(',', array_fill(0, count($values), '?'));
	}
}
