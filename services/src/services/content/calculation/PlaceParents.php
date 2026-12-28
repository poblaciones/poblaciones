<?php

namespace helena\services\content\calculation;

use helena\db\content\PlaceCalculationModel;

/** Qué lugar contiene a cada uno, por la cadena de ítems o, si no la hay, por población compartida. */
class PlaceParents
{
	private const MIN_SHARE = 0.5;

	private PlaceCalculationModel $model;
	private array $containerByItem = [];

	/** @return array id de lugar => id del lugar que lo contiene; nulo en el país */
	public function Resolve(array $places, array $itemTree) : array
	{
		$this->model = new PlaceCalculationModel();
		$countryPlaceId = null;
		foreach ($places as $place)
		{
			if (intval($place['cpl_is_country']) === 1)
				$countryPlaceId = intval($place['cpc_id']);
			if (intval($place['cpc_has_page']) === 1 && intval($place['cpl_is_grouping']) === 0)
				$this->containerByItem[intval($place['ItemId'])] = intval($place['cpc_id']);
		}

		$parents = [];
		$pendingByLevel = [];
		foreach ($places as $place)
		{
			$placeId = intval($place['cpc_id']);
			$parents[$placeId] = $this->ContainerInChain(intval($place['ItemId']), $itemTree);
			$isCountry = intval($place['cpl_is_country']) === 1;
			if (!$isCountry && ($parents[$placeId] === null || $parents[$placeId] === $countryPlaceId))
			{
				$parents[$placeId] = $countryPlaceId;
				if (intval($place['cpl_is_grouping']) === 0)
					$pendingByLevel[intval($place['cpc_place_level_id'])][intval($place['ItemId'])] = $placeId;
			}
		}
		return $this->ResolveByGeography($parents, $pendingByLevel);
	}

	private function ContainerInChain(int $itemId, array $itemTree) : ?int
	{
		foreach (PlaceFinisher::Ancestors($itemId, $itemTree) as $ancestorId)
		{
			if (array_key_exists($ancestorId, $this->containerByItem))
				return $this->containerByItem[$ancestorId];
		}
		return null;
	}

	private function ResolveByGeography(array $parents, array $pendingByLevel) : array
	{
		$regionIds = [];
		foreach ($this->model->EnabledLevels() as $level)
			$regionIds[intval($level['Id'])] = $this->model->RegionIdsOfBoundary($level['BoundaryId']);

		foreach ($pendingByLevel as $levelId => $pending)
		{
			foreach ($this->model->ContainerLevelIds($levelId) as $containerLevelId)
			{
				if (count($pending) > 0)
				{
					foreach ($this->LargestShares($regionIds[$containerLevelId], $regionIds[$levelId]) as $itemId => $containerItemId)
					{
						if (array_key_exists($itemId, $pending))
						{
							$parents[$pending[$itemId]] = $this->containerByItem[$containerItemId];
							unset($pending[$itemId]);
						}
					}
				}
			}
		}
		return $parents;
	}

	/** @return array ítem => contenedor que reúne la mayor parte de su población, si es al menos la mitad */
	private function LargestShares(array $containerRegionIds, array $memberRegionIds) : array
	{
		$populations = [];
		foreach ($this->model->ItemPopulations($memberRegionIds) as $row)
			$populations[intval($row['ItemId'])] = floatval($row['Population']);

		$containers = [];
		$largest = [];
		foreach ($this->model->SharedPopulation($containerRegionIds, $memberRegionIds) as $row)
		{
			$itemId = intval($row['MemberItemId']);
			$containerItemId = intval($row['GroupItemId']);
			$shared = floatval($row['Shared']);
			if (array_key_exists($containerItemId, $this->containerByItem) && array_key_exists($itemId, $populations)
				&& $populations[$itemId] > 0 && $shared >= self::MIN_SHARE * $populations[$itemId]
				&& (!array_key_exists($itemId, $largest) || $shared > $largest[$itemId]))
			{
				$largest[$itemId] = $shared;
				$containers[$itemId] = $containerItemId;
			}
		}
		return $containers;
	}
}
