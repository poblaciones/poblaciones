<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;
use minga\framework\Profiling;

/** Lo que depende de todos los valores: qué lugares tienen ficha, su jerarquía, comparabilidad y regiones. */
class PlaceFinisher
{
	private const HOUSEHOLDS_MEASURE = 'hogares';
	// Parte de la población de un lugar que tiene que caer en una región para considerarlo suyo.
	private const FULL_MEMBER = 0.9;
	private const PARTIAL_MEMBER = 0.5;

	public function Finish() : void
	{
		$this->UpdatePopulations();
		$this->UpdateHasPage();
		(new PlaceCalculationModel())->CreatePopulationTables();
		$this->UpdateParentsAndSearchTexts();
		$this->UpdateComparability();
		$this->UpdateMembers();
	}

	private function LatestValueSql() : string
	{
		return "SELECT cpv_value FROM content_place_value FORCE INDEX (cpv_place_value_unique)
			JOIN content_measure_category ON cmc_id = cpv_measure_category_id
			JOIN content_measure ON cme_id = cmc_measure_id
			JOIN content_edition ON ced_id = cpv_edition_id
			WHERE cpv_place_id = cpc_id AND cme_key = ? ORDER BY ced_date DESC LIMIT 1";
	}

	private function UpdatePopulations() : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("UPDATE content_place SET cpc_population = (" . $this->LatestValueSql() . ")",
			[App::Settings()->Content()->ReferenceMeasure]);
		Profiling::EndTimer();
	}

	private function UpdateHasPage() : void
	{
		Profiling::BeginTimer();
		$settings = App::Settings()->Content();
		App::Db()->execute("UPDATE content_place SET cpc_has_page = IFNULL(cpc_population >= ?, 0)
			AND IFNULL((" . $this->LatestValueSql() . ") >= ?, 1)",
			[$settings->MinPopulation, self::HOUSEHOLDS_MEASURE, $settings->MinHouseholds]);
		// El país siempre tiene ficha.
		App::Db()->execute("UPDATE content_place JOIN content_place_level ON cpl_id = cpc_place_level_id
			SET cpc_has_page = 1 WHERE cpl_is_country = 1");
		$this->HideExceptions();
		Profiling::EndTimer();
	}

	private function HideExceptions() : void
	{
		Profiling::BeginTimer();
		$parents = $this->ItemTree();
		$exceptions = App::Db()->fetchAll("SELECT cpx_place_level_id AS LevelId, cpx_clipping_region_item_id AS ItemId
			FROM content_place_level_exception WHERE cpx_hide = 1");
		foreach ($exceptions as $exception)
		{
			$places = App::Db()->fetchAll("SELECT cpc_id, cpc_clipping_region_item_id FROM content_place WHERE cpc_place_level_id = ?",
				[$exception['LevelId']]);
			foreach ($places as $place)
			{
				$chain = self::Ancestors(intval($place['cpc_clipping_region_item_id']), $parents);
				$chain[] = intval($place['cpc_clipping_region_item_id']);
				if (in_array(intval($exception['ItemId']), $chain, true))
					App::Db()->execute("UPDATE content_place SET cpc_has_page = 0 WHERE cpc_id = ?", [$place['cpc_id']]);
			}
		}
		Profiling::EndTimer();
	}

	private function ItemTree() : array
	{
		$parents = [];
		foreach ((new PlaceCalculationModel())->ItemParents() as $item)
			$parents[intval($item['Id'])] = ['ParentId' => intval($item['ParentId']), 'Caption' => $item['Caption']];
		return $parents;
	}

	/** Ítems que contienen a uno, del más próximo al más lejano. */
	public static function Ancestors(int $itemId, array $tree) : array
	{
		$ancestors = [];
		$current = $itemId;
		while (array_key_exists($current, $tree) && $tree[$current]['ParentId'] > 0
			&& !in_array($tree[$current]['ParentId'], $ancestors, true))
		{
			$current = $tree[$current]['ParentId'];
			$ancestors[] = $current;
		}
		return $ancestors;
	}

	private function UpdateParentsAndSearchTexts() : void
	{
		Profiling::BeginTimer();
		$places = App::Db()->fetchAll("SELECT cpc_id, cpc_clipping_region_item_id AS ItemId, cpc_place_level_id, cpc_caption,
				cpc_has_page, cpc_parent_place_id, cpc_search_text, cpl_is_country, cpl_is_grouping
			FROM content_place JOIN content_place_level ON cpl_id = cpc_place_level_id");
		$parents = (new PlaceParents())->Resolve($places, $this->ItemTree());
		$captions = [];
		foreach ($places as $place)
			$captions[intval($place['cpc_id'])] = $place['cpc_caption'];

		foreach ($places as $place)
		{
			$placeId = intval($place['cpc_id']);
			$parentId = $parents[$placeId];
			$chain = [$place['cpc_caption']];
			$ancestorId = $parentId;
			while ($ancestorId !== null && count($chain) < 10)
			{
				$chain[] = $captions[$ancestorId];
				$ancestorId = $parents[$ancestorId];
			}
			$searchText = PlaceRegistry::SearchText($chain);
			if ($parentId != $place['cpc_parent_place_id'] || $searchText !== $place['cpc_search_text'])
				App::Db()->execute("UPDATE content_place SET cpc_parent_place_id = ?, cpc_search_text = ? WHERE cpc_id = ?",
					[$parentId, $searchText, $placeId]);
		}
		Profiling::EndTimer();
	}

	private function UpdateComparability() : void
	{
		Profiling::BeginTimer();
		$settings = App::Settings()->Content();
		$rows = App::Db()->fetchAll("SELECT cpe_id AS Id, cpe_place_id AS PlaceId, ced_date AS Date, cpe_area_m2 AS Area,
				cpv_value AS Population, cpe_is_comparable AS IsComparable
			FROM content_place_edition
			JOIN content_edition ON ced_id = cpe_edition_id
			LEFT JOIN content_place_value ON cpv_place_id = cpe_place_id AND cpv_edition_id = cpe_edition_id
				AND cpv_measure_category_id = (SELECT MIN(cmc_id) FROM content_measure_category
					JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = ?)
			ORDER BY cpe_place_id, ced_date DESC", [$settings->ReferenceMeasure]);
		$byPlace = [];
		foreach ($rows as $row)
			$byPlace[$row['PlaceId']][] = $row;

		foreach ($byPlace as $editions)
		{
			$flags = Comparability::Flags($editions, $settings->ComparableAreaRange, $settings->ComparableGrowthRange);
			foreach ($editions as $position => $edition)
			{
				if (intval($flags[$position]) !== intval($edition['IsComparable']))
					App::Db()->execute("UPDATE content_place_edition SET cpe_is_comparable = ? WHERE cpe_id = ?",
						[intval($flags[$position]), $edition['Id']]);
			}
		}
		Profiling::EndTimer();
	}

	/** Una región reúne provincias completas y, de las que quedan divididas, sus departamentos. */
	private function UpdateMembers() : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_place_member");
		$groupingLevels = App::Db()->fetchAll("SELECT cpl_id, cpl_boundary_id FROM content_place_level
			WHERE cpl_is_grouping = 1 AND cpl_is_enabled = 1");
		foreach ($groupingLevels as $level)
		{
			$childLevel = $this->FirstChildLevel(intval($level['cpl_id']));
			if ($childLevel !== null)
			{
				$this->AddMembers($level, $childLevel, self::FULL_MEMBER);
				$grandchildLevel = $this->FirstChildLevel(intval($childLevel['cpl_id']));
				if ($grandchildLevel !== null)
					$this->AddMembers($level, $grandchildLevel, self::PARTIAL_MEMBER);
			}
		}
		Profiling::EndTimer();
	}

	private function FirstChildLevel(int $levelId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT cpl_id, cpl_boundary_id FROM content_place_level_child
			JOIN content_place_level ON cpl_id = cph_child_place_level_id
			WHERE cph_place_level_id = ? AND cpl_is_enabled = 1 ORDER BY cph_order LIMIT 1", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	private function AddMembers(array $groupingLevel, array $memberLevel, float $minShare) : void
	{
		Profiling::BeginTimer();
		$model = new PlaceCalculationModel();
		$groupingRegionIds = $model->RegionIdsOfBoundary($groupingLevel['cpl_boundary_id']);
		$memberRegionIds = $model->RegionIdsOfBoundary($memberLevel['cpl_boundary_id']);
		$populations = [];
		foreach ($model->ItemPopulations($memberRegionIds) as $row)
			$populations[intval($row['ItemId'])] = floatval($row['Population']);

		foreach ($model->SharedPopulation($groupingRegionIds, $memberRegionIds) as $row)
		{
			$memberItemId = intval($row['MemberItemId']);
			if (array_key_exists($memberItemId, $populations) && $populations[$memberItemId] > 0
				&& floatval($row['Shared']) >= $minShare * $populations[$memberItemId])
			{
				App::Db()->execute("INSERT IGNORE INTO content_place_member (cpm_place_id, cpm_member_place_id)
					SELECT grouping.cpc_id, member.cpc_id FROM content_place AS grouping
					JOIN content_place AS member ON member.cpc_clipping_region_item_id = ?
					WHERE grouping.cpc_clipping_region_item_id = ?", [$memberItemId, $row['GroupItemId']]);
			}
		}
		Profiling::EndTimer();
	}
}
