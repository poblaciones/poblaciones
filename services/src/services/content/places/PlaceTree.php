<?php

namespace helena\services\content\places;

use helena\db\content\PlaceModel;

/** Relaciones entre lugares: quién contiene a quién y en qué niveles se desagrega. */
class PlaceTree
{
	private PlaceModel $model;
	private array $levels = [];
	private array $childLevels = [];
	private array $exceptions;

	public function __construct(PlaceModel $model)
	{
		$this->model = $model;
		foreach ($model->Levels() as $level)
			$this->levels[intval($level['LevelId'])] = $level;
		foreach ($model->ChildLevels() as $row)
			$this->childLevels[intval($row['LevelId'])][] = intval($row['ChildLevelId']);
		$this->exceptions = $model->Exceptions();
	}

	public function Levels() : array
	{
		return $this->levels;
	}

	public function CountryLevelId() : ?int
	{
		foreach ($this->levels as $levelId => $level)
		{
			if (intval($level['IsCountry']) === 1)
				return $levelId;
		}
		return null;
	}

	/** Contenedores del lugar, del más próximo al país. */
	public function Containers(array $place) : array
	{
		$containers = [];
		$parentId = $place['ParentPlaceId'];
		while ($parentId !== null && count($containers) < 10)
		{
			$found = $this->model->FindByIds([$parentId]);
			$parentId = null;
			if (count($found) === 1)
			{
				$containers[] = $found[0];
				$parentId = $found[0]['ParentPlaceId'];
			}
		}
		return $containers;
	}

	/**
	 * Primer nivel de desagregación que tiene lugares adentro.
	 * La lista de interiores de la ficha no usa los niveles que reúnen (el país lista provincias).
	 * @param array $counts nivel => cantidad de lugares que el lugar tiene adentro
	 */
	public function InteriorLevelId(array $place, array $counts, bool $allowGrouping) : ?int
	{
		$children = $this->childLevels[intval($place['LevelId'])] ?? [];
		foreach ($children as $levelId)
		{
			if (array_key_exists($levelId, $this->levels) && array_key_exists($levelId, $counts)
				&& ($allowGrouping || intval($this->levels[$levelId]['IsGrouping']) === 0))
				return $levelId;
		}
		return null;
	}

	/** Niveles en que se desagrega uno y que tienen delimitación propia para calcular. */
	public function DrillLevelIds(int $levelId) : array
	{
		$ids = [];
		foreach ($this->childLevels[$levelId] ?? [] as $childId)
		{
			if (array_key_exists($childId, $this->levels) && intval($this->levels[$childId]['IsGrouping']) === 0
				&& $this->levels[$childId]['BoundaryId'] !== null)
				$ids[] = $childId;
		}
		return $ids;
	}

	/** Nombre del nivel de un lugar, con las excepciones según dónde está. */
	public function ClassCaption(array $place, array $containers, bool $plural = false) : string
	{
		$exception = $this->FindException(intval($place['LevelId']), $place, $containers);
		if ($exception !== null)
		{
			if ($plural)
				return $exception['CaptionPlural'];
			return $exception['Caption'];
		}
		if ($plural)
			return $place['LevelCaptionPlural'];
		return $place['LevelCaption'];
	}

	/** Nombre en plural de un nivel dentro de un lugar. */
	public function PluralCaption(int $levelId, array $container, array $containers) : string
	{
		$exception = $this->FindException($levelId, $container, $containers);
		if ($exception !== null)
			return $exception['CaptionPlural'];
		return $this->levels[$levelId]['LevelCaptionPlural'];
	}

	private function FindException(int $levelId, array $place, array $containers) : ?array
	{
		$itemIds = [intval($place['Id'])];
		foreach ($containers as $container)
			$itemIds[] = intval($container['Id']);
		foreach ($this->exceptions as $exception)
		{
			if (intval($exception['LevelId']) === $levelId && in_array(intval($exception['ItemId']), $itemIds, true))
				return $exception;
		}
		return null;
	}

	/** «Municipio de Córdoba». */
	public function Describe(array $place, array $containers) : string
	{
		$names = [];
		foreach ($containers as $container)
		{
			if (intval($container['IsCountry']) !== 1 && $container['Caption'] !== $place['Caption']
				&& !in_array($container['Caption'], $names, true))
				$names[] = $container['Caption'];
		}
		$description = $this->ClassCaption($place, $containers);
		if (count($names) > 0)
			$description .= ' de ' . implode(', ', $names);
		return $description;
	}
}
