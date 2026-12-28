<?php

namespace helena\services\content\places;

use helena\classes\App;
use helena\db\content\PlaceModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Tabla de los lugares de un nivel dentro de otro lugar. */
class PlaceListService extends BaseService
{
	private PlaceModel $model;
	private PlaceTree $tree;
	private PlaceValues $values;
	private array $rows;
	private array $comparable = [];
	private string $edition;

	public function GetPlaceList(string $levelSlug, int $containerItemId, ?string $edition) : array
	{
		Profiling::BeginTimer();
		$this->model = new PlaceModel();
		$this->tree = new PlaceTree($this->model);
		$container = $this->model->FindByItem($containerItemId);
		if ($container === null)
			throw new PublicException('No hay una ficha para ese lugar.');
		$contents = new PlaceContents($this->model, $container);
		$levelId = $this->LevelIdBySlug($levelSlug, $contents->Counts());

		$this->rows = $contents->OfLevel($levelId);
		$placeIds = array_column($this->rows, 'PlaceId');
		$this->values = new PlaceValues($this->model, $placeIds);
		$this->comparable = $this->model->ComparableFlags($placeIds);
		$this->edition = $this->ResolveEdition($edition);
		$containers = $this->tree->Containers($container);

		$columns = $this->BuildColumns();
		$ret = [
			'Container' => ['Id' => intval($container['Id']), 'Caption' => $container['Caption']],
			'Breadcrumb' => $this->BuildBreadcrumb($container, $containers),
			'LevelSlug' => $levelSlug,
			'Levels' => $this->BuildLevels($container, $containers, $contents->Counts()),
			'Editions' => $this->BuildEditions(),
			'Edition' => $this->edition,
			'Columns' => $columns['Columns'],
			'Rows' => $columns['Rows'],
			'Sources' => PlaceSources::Build($this->model, $this->values, $columns['Shown']),
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function LevelIdBySlug(string $slug, array $counts) : int
	{
		foreach ($this->tree->Levels() as $levelId => $level)
		{
			if ($level['LevelSlug'] === $slug && array_key_exists($levelId, $counts))
				return $levelId;
		}
		throw new PublicException('No hay lugares de ese tipo aquí.');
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

	private function BuildBreadcrumb(array $container, array $containers) : array
	{
		$steps = [];
		foreach (array_reverse($containers) as $step)
			$steps[] = ['Id' => intval($step['Id']), 'Caption' => $step['Caption']];
		$steps[] = ['Id' => intval($container['Id']), 'Caption' => $container['Caption']];
		return $steps;
	}

	private function BuildLevels(array $container, array $containers, array $counts) : array
	{
		$levels = [];
		foreach ($this->tree->Levels() as $levelId => $level)
		{
			if (array_key_exists($levelId, $counts) && intval($level['IsCountry']) === 0)
				$levels[] = ['Slug' => $level['LevelSlug'], 'Caption' => $this->tree->PluralCaption($levelId, $container, $containers)];
		}
		return $levels;
	}

	private function BuildEditions() : array
	{
		$key = App::Settings()->Content()->ReferenceMeasure;
		$editions = [];
		foreach (array_reverse($this->values->ReferenceEditions()) as $edition)
		{
			$hasData = false;
			foreach ($this->rows as $row)
			{
				if ($this->values->Single(intval($row['PlaceId']), $key, $edition['Edition']) !== null)
					$hasData = true;
			}
			$editions[] = ['Edition' => $edition['Edition'], 'Caption' => $edition['Caption'], 'HasData' => $hasData];
		}
		return $editions;
	}

	/** Población, su variación y las categorías con encabezado de tabla. Una columna sin ningún dato no se muestra. */
	private function BuildColumns() : array
	{
		$candidates = $this->PopulationColumns();
		foreach ($this->values->Measures() as $measure)
		{
			foreach ($measure['Categories'] as $position => $category)
			{
				if ($category['TableCaption'] !== null && $category['TableCaption'] !== ''
					&& $measure['Key'] !== App::Settings()->Content()->ReferenceMeasure)
					$candidates[] = $this->CategoryColumn($measure, $position, $category);
			}
		}

		$columns = [];
		$shown = [];
		$cells = [];
		foreach ($candidates as $candidate)
		{
			$hasData = false;
			foreach ($candidate['Cells'] as $cell)
			{
				if ($cell !== null)
					$hasData = true;
			}
			if ($hasData)
			{
				$columns[] = $candidate['Column'];
				$cells[] = $candidate['Cells'];
				$shown = array_merge($shown, $candidate['Shown']);
			}
		}

		$rows = [];
		foreach ($this->rows as $position => $row)
		{
			$values = [];
			foreach ($cells as $column)
				$values[] = $column[$position];
			$rows[] = ['Id' => intval($row['Id']), 'Caption' => $row['Caption'], 'Values' => $values];
		}
		return ['Columns' => $columns, 'Rows' => $rows, 'Shown' => $shown];
	}

	private function PopulationColumns() : array
	{
		$key = App::Settings()->Content()->ReferenceMeasure;
		$previous = $this->values->PreviousEdition($this->edition);
		$populations = [];
		$changes = [];
		foreach ($this->rows as $row)
		{
			$placeId = intval($row['PlaceId']);
			$population = $this->values->Single($placeId, $key, $this->edition);
			$populations[] = $population;
			$changes[] = $this->Change($placeId, $population, $previous);
		}
		$measure = $this->values->MeasureByKey($key);
		$shown = [];
		if ($measure !== null)
			$shown[] = [$measure, $this->edition];
		return [
			['Column' => ['Key' => 'population', 'Caption' => 'Población ' . $this->edition, 'IsPercentage' => false],
				'Cells' => $populations, 'Shown' => $shown],
			['Column' => ['Key' => 'change', 'Caption' => 'Variación ' . $previous . '-' . $this->edition, 'IsPercentage' => true],
				'Cells' => $changes, 'Shown' => []],
		];
	}

	private function Change(int $placeId, ?float $population, ?string $previous) : ?float
	{
		if ($population === null || $previous === null || !$this->IsComparable($placeId, $this->edition)
			|| !$this->IsComparable($placeId, $previous))
			return null;
		$previousPopulation = $this->values->Single($placeId, App::Settings()->Content()->ReferenceMeasure, $previous);
		if ($previousPopulation === null || $previousPopulation <= 0)
			return null;
		return ($population / $previousPopulation - 1) * 100;
	}

	private function IsComparable(int $placeId, string $edition) : bool
	{
		return ($this->comparable[$placeId][$edition] ?? true);
	}

	private function CategoryColumn(array $measure, int $position, array $category) : array
	{
		$cells = [];
		$editions = [];
		$isPercentage = $measure['Kind'] === 'P';
		foreach ($this->rows as $row)
		{
			$placeId = intval($row['PlaceId']);
			$cell = null;
			$edition = $this->values->EditionOf($measure, $placeId, $this->edition);
			if ($edition !== null)
			{
				$values = $this->values->MeasureValues($measure, $placeId, $edition, $this->edition);
				if ($values !== null)
				{
					$cell = $this->CellValue($values[$position], $measure['Kind']);
					$editions[$edition] = true;
				}
			}
			$cells[] = $cell;
		}
		$shown = [];
		foreach (array_keys($editions) as $edition)
			$shown[] = [$measure, strval($edition)];
		return ['Column' => ['Key' => 'category' . $category['Id'], 'Caption' => $category['TableCaption'],
			'IsPercentage' => $isPercentage], 'Cells' => $cells, 'Shown' => $shown];
	}

	private function CellValue(array $pair, string $kind) : ?float
	{
		[$value, $total] = $pair;
		if ($kind === 'P')
		{
			if ($total === null || $total <= 0)
				return null;
			return $value / $total * 100;
		}
		if ($kind === 'R')
			return $value / $total;
		return $value;
	}
}
