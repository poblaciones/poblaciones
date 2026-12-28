<?php

namespace helena\services\content\places;

use helena\db\content\PlaceModel;

/**
 * Los lugares que reúne un lugar. En el país no se leen todos: se cuentan por nivel y se pide
 * solo el nivel que se va a mostrar.
 */
class PlaceContents
{
	private PlaceModel $model;
	private ?array $places = null;
	private array $counts = [];

	public function __construct(PlaceModel $model, array $place)
	{
		$this->model = $model;
		if (intval($place['IsCountry']) === 1)
		{
			foreach ($model->CountByLevel() as $row)
				$this->counts[intval($row['LevelId'])] = intval($row['Total']);
		}
		else
		{
			$this->places = $this->Read($place);
			foreach ($this->places as $item)
			{
				$levelId = intval($item['LevelId']);
				if (!array_key_exists($levelId, $this->counts))
					$this->counts[$levelId] = 0;
				$this->counts[$levelId]++;
			}
		}
	}

	private function Read(array $place) : array
	{
		if (intval($place['IsGrouping']) !== 1)
			return $this->model->DescendantsOf([$place['PlaceId']]);
		$members = $this->model->MembersOf(intval($place['PlaceId']));
		$inside = $this->model->DescendantsOf(array_column($members, 'PlaceId'));
		$all = [];
		foreach (array_merge($members, $inside) as $item)
			$all[$item['PlaceId']] = $item;
		return array_values($all);
	}

	/** @return array nivel => cantidad de lugares */
	public function Counts() : array
	{
		return $this->counts;
	}

	public function OfLevel(?int $levelId) : array
	{
		if ($levelId === null)
			return [];
		if ($this->places === null)
			return $this->model->ByLevel($levelId);
		return array_values(array_filter($this->places, fn ($item) => intval($item['LevelId']) === $levelId));
	}
}
