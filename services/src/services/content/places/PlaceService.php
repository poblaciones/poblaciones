<?php

namespace helena\services\content\places;

use helena\classes\App;
use helena\db\content\PlaceModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Ficha de un lugar para una edición. */
class PlaceService extends BaseService
{
	private PlaceModel $model;
	private PlaceTree $tree;
	private PlaceValues $values;
	private array $place;
	private array $containers;
	private string $edition;
	/** Lugar, contenedores y contenidos a comparar, en ese orden. */
	private array $chain;
	private array $interiors;
	private PlaceContents $contents;
	private ?int $listLevelId;
	private array $listPlaces;

	public function GetPlace(int $itemId, ?string $edition) : array
	{
		Profiling::BeginTimer();
		$this->Load($itemId, $edition);
		$measures = $this->BuildMeasures();
		$ret = [
			'Place' => $this->BuildPlace(),
			'Breadcrumb' => $this->BuildBreadcrumb(),
			'Editions' => $this->BuildEditions(),
			'Edition' => $this->edition,
			'Summary' => $this->BuildSummary(),
			'Measures' => $measures['Measures'],
			'Interiors' => $this->BuildInteriorList(),
			'Regions' => $this->BuildRegions(),
			'Tables' => $this->BuildTables(),
			'Silhouette' => $this->BuildSilhouette(),
			'Sources' => PlaceSources::Build($this->model, $this->values, $measures['Shown']),
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function Load(int $itemId, ?string $edition) : void
	{
		$this->model = new PlaceModel();
		$place = $this->model->FindByItem($itemId);
		if ($place === null)
			throw new PublicException('No hay una ficha para ese lugar.');
		$this->place = $place;
		$this->tree = new PlaceTree($this->model);
		$this->containers = $this->tree->Containers($place);

		$this->contents = new PlaceContents($this->model, $place);
		$counts = $this->contents->Counts();
		$this->interiors = $this->contents->OfLevel($this->tree->InteriorLevelId($place, $counts, true));
		$this->listLevelId = $this->tree->InteriorLevelId($place, $counts, false);
		$this->listPlaces = $this->contents->OfLevel($this->listLevelId);
		$this->chain = $this->BuildChain();

		$placeIds = array_merge(array_column($this->chain, 'PlaceId'), array_column($this->interiors, 'PlaceId'),
			array_column($this->listPlaces, 'PlaceId'));
		if (intval($place['IsGrouping']) === 1)
			$placeIds = array_merge($placeIds, array_column($this->model->MembersOf(intval($place['PlaceId'])), 'PlaceId'));
		$this->values = new PlaceValues($this->model, array_values(array_unique($placeIds)));
		$this->edition = $this->ResolveEdition($edition);
	}

	private function ResolveEdition(?string $edition) : string
	{
		$editions = array_column($this->values->ReferenceEditions(), 'Edition');
		if (count($editions) === 0)
			throw new PublicException('Las cifras de los lugares todavía no se calcularon.');
		if ($edition !== null && in_array($edition, $editions, true))
			return $edition;
		return $editions[0];
	}

	/** El lugar, los que lo contienen y, en una provincia, las regiones que la reúnen. */
	private function BuildChain() : array
	{
		$chain = [$this->place];
		$containers = $this->containers;
		// Solo los que cuelgan del país (las provincias) se comparan con su región.
		$isFirstDivision = count($containers) === 1 && intval($containers[0]['IsCountry']) === 1;
		if ($isFirstDivision && intval($this->place['IsGrouping']) !== 1)
			$containers = array_merge($this->model->GroupingsOf(intval($this->place['PlaceId'])), $containers);
		return array_merge($chain, $containers);
	}

	private function BuildPlace() : array
	{
		return [
			'Id' => intval($this->place['Id']),
			'Caption' => $this->place['Caption'],
			'Description' => $this->tree->Describe($this->place, $this->containers),
			'IsCountry' => intval($this->place['IsCountry']) === 1,
		];
	}

	private function BuildBreadcrumb() : array
	{
		$steps = [];
		foreach (array_reverse($this->containers) as $container)
			$steps[] = ['Id' => intval($container['Id']), 'Caption' => $container['Caption']];
		$steps[] = ['Id' => intval($this->place['Id']), 'Caption' => $this->place['Caption']];
		return $steps;
	}

	private function BuildEditions() : array
	{
		$key = App::Settings()->Content()->ReferenceMeasure;
		$editions = [];
		foreach (array_reverse($this->values->ReferenceEditions()) as $edition)
			$editions[] = ['Edition' => $edition['Edition'], 'Caption' => $edition['Caption'],
				'HasData' => $this->values->Single(intval($this->place['PlaceId']), $key, $edition['Edition']) !== null];
		return $editions;
	}

	private function BuildSummary() : array
	{
		$placeId = intval($this->place['PlaceId']);
		$key = App::Settings()->Content()->ReferenceMeasure;
		$population = $this->values->Single($placeId, $key, $this->edition);
		$previous = $this->values->PreviousEdition($this->edition);
		$comparable = $this->model->IsComparable($placeId, $this->edition);

		$change = null;
		if ($previous !== null && $comparable && $this->model->IsComparable($placeId, $previous))
		{
			$previousPopulation = $this->values->Single($placeId, $key, $previous);
			if ($population !== null && $previousPopulation !== null && $previousPopulation > 0)
				$change = ($population / $previousPopulation - 1) * 100;
		}
		$summary = ['Population' => $population, 'Households' => $this->values->Single($placeId, 'hogares', $this->edition),
			'Change' => $change, 'PreviousEdition' => $previous, 'IsComparable' => $comparable,
			'LatestEdition' => $this->values->ReferenceEditions()[0]['Edition'], 'Caption' => null, 'Note' => null];
		foreach ($this->values->ReferenceEditions() as $edition)
		{
			if ($edition['Edition'] === $this->edition)
			{
				$summary['Caption'] = $edition['Caption'];
				$summary['Note'] = $edition['Note'];
			}
		}
		return $summary;
	}

	/** Las medidas que el lugar tiene, con sus valores y los de los lugares con que se compara. */
	private function BuildMeasures() : array
	{
		$measures = [];
		$shown = [];
		$reference = $this->values->MeasureByKey(App::Settings()->Content()->ReferenceMeasure);
		if ($reference !== null)
			$shown[] = [$reference, $this->edition];

		foreach ($this->values->Measures() as $measure)
		{
			if ($measure['Chart'] === 'B' || $measure['Chart'] === 'F')
			{
				$edition = $this->values->EditionOf($measure, intval($this->place['PlaceId']), $this->edition);
				if ($edition !== null)
				{
					$built = $this->BuildMeasure($measure, $edition);
					if ($built !== null)
					{
						$measures[] = $built;
						$shown[] = [$measure, $edition];
					}
				}
			}
		}
		return ['Measures' => $measures, 'Shown' => $shown];
	}

	private function BuildMeasure(array $measure, string $edition) : ?array
	{
		$values = $this->values->MeasureValues($measure, intval($this->place['PlaceId']), $edition, $this->edition);
		if ($values === null)
			return null;

		$chain = $this->BuildComparisonRows($this->chain, $measure, $edition);
		$interiors = $this->BuildComparisonRows($this->interiors, $measure, $edition);
		$interiors = array_merge($interiors, $this->PartialRows($measure, $edition));

		$missing = [];
		$found = array_column($interiors, 'Id');
		foreach ($this->interiors as $interior)
		{
			if (!in_array(intval($interior['Id']), $found, true))
				$missing[] = $interior['Caption'];
		}

		$categories = [];
		foreach ($measure['Categories'] as $category)
			$categories[] = $category['Caption'];

		return ['Key' => $measure['Key'], 'Caption' => $measure['Caption'], 'Unit' => $measure['Unit'], 'Kind' => $measure['Kind'],
			'Chart' => $measure['Chart'], 'Palette' => $measure['Palette'], 'Edition' => $edition, 'Categories' => $categories,
			'Chain' => $this->RemoveRepeatedTerritories($chain), 'Interiors' => $interiors, 'Missing' => $missing];
	}

	private function BuildComparisonRows(array $places, array $measure, string $edition) : array
	{
		$rows = [];
		$names = array_column(array_merge($this->chain, $this->interiors), 'Caption', 'PlaceId');
		foreach ($places as $place)
		{
			$values = $this->values->MeasureValues($measure, intval($place['PlaceId']), $edition, $this->edition);
			if ($values !== null)
				$rows[] = ['Id' => intval($place['Id']), 'Caption' => $this->RowCaption($place, $names), 'Values' => $values,
					'Population' => floatval($place['Population']), 'IsSelected' => $place['PlaceId'] == $this->place['PlaceId']];
		}
		return $rows;
	}

	/** «Total país», y el nivel entre paréntesis cuando dos filas se llaman igual. */
	private function RowCaption(array $place, array $names) : string
	{
		if (intval($place['IsCountry']) === 1)
			return 'Total país';
		foreach ($names as $placeId => $caption)
		{
			if ($placeId != $place['PlaceId'] && $caption === $place['Caption'])
				return $place['Caption'] . ' (' . mb_strtolower($this->tree->ClassCaption($place, $this->containers)) . ')';
		}
		return $place['Caption'];
	}

	/** Palermo y la Comuna 14 son el mismo territorio: la fila no se repite. */
	private function RemoveRepeatedTerritories(array $chain) : array
	{
		$rows = [];
		foreach ($chain as $row)
		{
			$count = count($rows);
			if ($count === 0 || $rows[$count - 1]['Values'] != $row['Values'] || $rows[$count - 1]['Population'] != $row['Population'])
				$rows[] = $row;
		}
		return $rows;
	}

	/** Donde una región toma solo una parte de una provincia, esa parte es una fila más, con la suma de sus lugares. */
	private function PartialRows(array $measure, string $edition) : array
	{
		if (intval($this->place['IsGrouping']) !== 1 || $measure['Kind'] === 'R')
			return [];
		$wholeIds = array_column($this->interiors, 'PlaceId');
		$parts = [];
		foreach ($this->model->MembersOf(intval($this->place['PlaceId'])) as $member)
		{
			if (!in_array($member['PlaceId'], $wholeIds) && $member['ParentPlaceId'] !== null
				&& !in_array($member['ParentPlaceId'], $wholeIds))
				$parts[$member['ParentPlaceId']][] = $member;
		}
		$rows = [];
		foreach ($this->model->FindByIds(array_keys($parts)) as $parent)
		{
			$sum = null;
			$population = 0;
			foreach ($parts[$parent['PlaceId']] as $part)
			{
				$values = $this->values->MeasureValues($measure, intval($part['PlaceId']), $edition, $this->edition);
				if ($values !== null)
				{
					$sum = self::Add($sum, $values);
					$population += floatval($part['Population']);
				}
			}
			if ($sum !== null)
				$rows[] = ['Id' => intval($parent['Id']), 'Caption' => $parent['Caption'] . ' (parte)', 'Values' => $sum,
					'Population' => $population, 'IsSelected' => false];
		}
		return $rows;
	}

	private static function Add(?array $sum, array $values) : array
	{
		if ($sum === null)
			return $values;
		foreach ($values as $position => [$value, $total])
		{
			$sum[$position][0] += $value;
			if ($total !== null)
				$sum[$position][1] += $total;
		}
		return $sum;
	}

	/** Lugares del nivel en que se desagrega, por población de la edición. */
	private function BuildInteriorList() : ?array
	{
		if ($this->listLevelId === null)
			return null;
		$key = App::Settings()->Content()->ReferenceMeasure;
		$rows = [];
		foreach ($this->listPlaces as $item)
		{
			$population = $this->values->Single(intval($item['PlaceId']), $key, $this->edition);
			if ($population !== null)
				$rows[] = ['Id' => intval($item['Id']), 'Caption' => $item['Caption'], 'Population' => $population];
		}
		usort($rows, fn ($a, $b) => $b['Population'] <=> $a['Population']);
		return ['LevelSlug' => $this->tree->Levels()[$this->listLevelId]['LevelSlug'],
			'Caption' => $this->tree->PluralCaption($this->listLevelId, $this->place, $this->containers), 'Places' => $rows];
	}

	private function BuildRegions() : array
	{
		$regions = [];
		if (intval($this->place['IsCountry']) === 1)
		{
			foreach ($this->tree->Levels() as $levelId => $level)
			{
				if (intval($level['IsGrouping']) === 1 && array_key_exists($levelId, $this->contents->Counts()))
				{
					foreach ($this->contents->OfLevel($levelId) as $item)
						$regions[] = ['Id' => intval($item['Id']), 'Caption' => $item['Caption']];
				}
			}
		}
		return $regions;
	}

	/** Tablas disponibles: un acceso por nivel que tiene lugares adentro. */
	private function BuildTables() : array
	{
		$counts = $this->contents->Counts();
		$tables = [];
		foreach ($this->tree->Levels() as $levelId => $level)
		{
			if (array_key_exists($levelId, $counts) && intval($level['IsGrouping']) === 0 && intval($level['IsCountry']) === 0)
				$tables[] = ['LevelSlug' => $level['LevelSlug'],
					'Caption' => $this->tree->PluralCaption($levelId, $this->place, $this->containers), 'Count' => $counts[$levelId]];
		}
		return $tables;
	}

	private function BuildSilhouette() : ?array
	{
		$json = $this->model->Silhouette(intval($this->place['PlaceId']));
		if ($json === null)
			return null;
		$silhouette = json_decode($json, true);
		$captions = array_column($this->model->CaptionsByItem(array_column($silhouette['neighbors'], 0)), 'Caption', 'Id');
		$neighbors = [];
		foreach ($silhouette['neighbors'] as [$itemId, $path])
		{
			if (array_key_exists($itemId, $captions))
				$neighbors[] = ['Id' => $itemId, 'Caption' => $captions[$itemId], 'Path' => $path];
		}
		return ['Outline' => $silhouette['outline'], 'Background' => $silhouette['background'], 'Neighbors' => $neighbors];
	}
}
