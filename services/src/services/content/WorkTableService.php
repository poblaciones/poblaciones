<?php

namespace helena\services\content;

use helena\classes\Links;
use helena\classes\metrics\ResolvedValue;
use helena\db\content\PublicWorkModel;
use helena\db\content\PlaceCalculationModel;
use helena\db\content\PlaceModel;
use helena\db\content\WorkTableModel;
use helena\services\common\BaseService;
use helena\services\content\places\PlaceContents;
use helena\services\content\places\PlaceTree;
use helena\services\frontend\SelectedMetricService;
use helena\services\mcp\McpMapRoute;
use minga\framework\Profiling;
use minga\framework\PublicException;

/**
 * Un indicador de una cartografía, desagregado por el primer nivel de lugar (provincias) o,
 * si se indica un lugar, por los lugares que tiene adentro.
 */
class WorkTableService extends BaseService
{
	private WorkTableModel $model;

	public function GetWorkMetricTable(int $workId, int $metricId, ?int $versionId, ?int $variableId,
		?int $placeItemId = null) : array
	{
		Profiling::BeginTimer();
		$this->model = new WorkTableModel();
		$selected = (new SelectedMetricService())->GetSelectedMetric($metricId, false);
		if ($selected === null || count($selected->Versions) === 0)
			throw new PublicException('El indicador no está disponible.');

		$versionPosition = $this->VersionPosition($selected->Versions, $versionId, $workId);
		$version = $selected->Versions[$versionPosition];
		// Los niveles van de mayor a menor agregación: el último es el más detallado.
		$level = $version->Levels[count($version->Levels) - 1];
		$variable = $this->Variable($level, $variableId);

		$editions = [];
		foreach ($selected->Versions as $item)
			$editions[] = ['VersionId' => $item->Version->Id, 'Caption' => $item->Version->Name];
		$variables = [];
		foreach ($level->Variables as $item)
			$variables[] = ['Id' => $item->Id, 'Caption' => $item->Name];

		$sourceWorkId = $version->Version->WorkId;
		$tree = new PlaceTree(new PlaceModel());
		$scope = $this->Scope($tree, $placeItemId);
		$ret = [
			'MetricId' => $metricId,
			'Caption' => $selected->Metric->Name,
			'Editions' => $editions,
			'VersionId' => $version->Version->Id,
			'Variables' => $variables,
			'VariableId' => $variable->Id,
			'Source' => $this->Source($sourceWorkId),
			'MapUrl' => Links::GetWorkMetricUrl($workId, McpMapRoute::BuildMetric($metricId, $versionPosition, null, null, false)),
			'Place' => $scope['Place'],
			'Table' => $this->BuildTable($level, $variable, $scope, $tree),
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function Source(int $workId) : array
	{
		$data = (new PublicWorkModel())->CitationData($workId);
		return ['Id' => $workId, 'Caption' => $data['Caption'],
			'Citation' => SourceCitation::Build($data['Authors'], $data['PublicationDate'], $data['Caption']),
			'Url' => Links::GetWorkStableUrl(Links::GetWorkUrl($workId), $workId)];
	}

	/** La edición pedida o, si no, la más reciente de la propia cartografía. */
	private function VersionPosition(array $versions, ?int $versionId, int $workId) : int
	{
		$position = count($versions) - 1;
		$found = null;
		foreach ($versions as $index => $version)
		{
			if ($versionId !== null && intval($version->Version->Id) === $versionId)
				return $index;
			if (intval($version->Version->WorkId) === $workId)
				$found = $index;
		}
		if ($found !== null)
			return $found;
		return $position;
	}

	private function Variable($level, ?int $variableId)
	{
		foreach ($level->Variables as $variable)
		{
			if ($variableId !== null && intval($variable->Id) === $variableId)
				return $variable;
		}
		$selected = intval($level->SelectedVariableIndex);
		if ($selected >= count($level->Variables))
			$selected = 0;
		return $level->Variables[$selected];
	}

	/** Con particiones obligatorias, sumar todas contaría varias veces lo mismo: se toma la primera. */
	private function Partition($level) : ?int
	{
		if (!$level->Partitions || !$level->Partitions->Mandatory)
			return null;
		$values = array_values((array) $level->Partitions->Values);
		$first = (array) $values[0];
		return intval($first['Value'] ?? $first['Id']);
	}

	/** Qué lugares forman las filas y de qué se toma el total. */
	private function Scope(PlaceTree $tree, ?int $placeItemId) : array
	{
		if ($placeItemId === null)
			return $this->CountryScope();
		return $this->PlaceScope($tree, $placeItemId);
	}

	private function CountryScope() : array
	{
		$tableLevel = $this->model->TableLevel();
		$scope = ['Place' => null, 'Level' => $tableLevel, 'Items' => [], 'ItemIds' => null,
			'TotalRegionIds' => null, 'TotalItemIds' => null];
		if ($tableLevel !== null)
			$scope['Items'] = (new PlaceModel())->ByLevel(intval($tableLevel['LevelId']));
		return $scope;
	}

	private function PlaceScope(PlaceTree $tree, int $placeItemId) : array
	{
		$model = new PlaceModel();
		$place = $model->FindByItem($placeItemId);
		if ($place === null || intval($place['IsCountry']) === 1 || intval($place['IsGrouping']) === 1)
			throw new PublicException('El lugar no está disponible.');

		$contents = new PlaceContents($model, $place);
		$levelId = $tree->InteriorLevelId($place, $contents->Counts(), false);
		if ($levelId === null)
			throw new PublicException('El lugar no tiene lugares adentro para desagregar.');

		$containers = $tree->Containers($place);
		$level = $tree->Levels()[$levelId];
		$items = $contents->OfLevel($levelId);
		$level = ['LevelId' => $levelId, 'BoundaryId' => $level['BoundaryId'], 'Slug' => $level['LevelSlug'],
			'Caption' => $tree->ClassCaption($items[0], array_merge([$place], $containers)),
			'CaptionPlural' => $tree->PluralCaption($levelId, $place, $containers)];

		return ['Place' => ['Id' => intval($place['Id']), 'Caption' => $place['Caption']], 'Level' => $level,
			'Items' => $items, 'ItemIds' => array_column($items, 'Id'),
			'TotalRegionIds' => (new PlaceCalculationModel())->RegionIdsOfBoundary($tree->Levels()[intval($place['LevelId'])]['BoundaryId']),
			'TotalItemIds' => [$place['Id']]];
	}

	private function BuildTable($level, $variable, array $scope, PlaceTree $tree) : ?array
	{
		$tableLevel = $scope['Level'];
		if ($tableLevel === null)
			return null;
		$isCategorical = (bool) $variable->IsCategorical;
		$isNormalized = (bool) $variable->HasTotals;
		// Un índice no se puede sumar entre áreas: se muestra el promedio simple y no hay total.
		$isSummable = $isCategorical || $isNormalized || intval($variable->Decimals) === 0 || $variable->IsArea;
		$partition = $this->Partition($level);

		$rows = $this->model->Aggregate($level->Dataset->Table, intval($variable->Id), $partition,
			(new PlaceCalculationModel())->RegionIdsOfBoundary($tableLevel['BoundaryId']), $isCategorical, $scope['ItemIds']);
		if (count($rows) === 0)
			return null;
		$total = $this->model->Aggregate($level->Dataset->Table, intval($variable->Id), $partition,
			$scope['TotalRegionIds'], $isCategorical, $scope['TotalItemIds']);

		$items = $this->MarkDrillable($tree, $scope['Items']);
		$table = ['LevelSlug' => $tableLevel['Slug'], 'LevelCaption' => $tableLevel['Caption'],
			'LevelCaptionPlural' => $tableLevel['CaptionPlural'], 'IsCategorical' => $isCategorical,
			'IsNormalized' => $isNormalized, 'IsSummable' => $isSummable, 'Decimals' => intval($variable->Decimals),
			'Scale' => $this->Scale($variable), 'DataCaption' => $variable->DataCaption,
			'NormalizationCaption' => $variable->NormalizationCaption, 'Categories' => [], 'Rows' => [], 'Total' => null];
		if ($isCategorical)
			return $this->FillCategories($table, $variable, $items, $rows, $total);
		return $this->FillValues($table, $variable, $items, $rows, $total);
	}

	/** Indica en cada lugar si tiene otros adentro con los que armar una tabla. */
	private function MarkDrillable(PlaceTree $tree, array $items) : array
	{
		if (count($items) === 0)
			return [];
		$levelIds = $tree->DrillLevelIds(intval($items[0]['LevelId']));
		$parents = (new PlaceModel())->ParentsWithChildren(array_column($items, 'PlaceId'), $levelIds);
		foreach ($items as &$item)
			$item['CanDrill'] = in_array(intval($item['PlaceId']), $parents, true);
		unset($item);
		return $items;
	}

	private function RowHeader(array $item) : array
	{
		return ['Id' => intval($item['Id']), 'Caption' => $item['Caption'], 'CanDrill' => $item['CanDrill']];
	}

	private function Scale($variable) : float
	{
		if ($variable->NormalizationScale === null)
			return 1.0;
		return floatval($variable->NormalizationScale);
	}

	private function FillValues(array $table, $variable, array $items, array $rows, array $total) : array
	{
		$byItem = [];
		foreach ($rows as $row)
			$byItem[$row['ItemId']] = $row;
		foreach ($items as $item)
		{
			if (array_key_exists($item['Id'], $byItem))
				$table['Rows'][] = array_merge($this->RowHeader($item), $this->ValueOf($byItem[$item['Id']], $table));
		}
		if ($table['IsSummable'] && count($total) === 1)
			$table['Total'] = $this->ValueOf($total[0], $table);
		return $table;
	}

	/** @return array Value (resultado), Amount (cantidad) y Base (base de cálculo) */
	private function ValueOf(array $row, array $table) : array
	{
		if (!$table['IsSummable'])
			return ['Value' => floatval($row['Mean']), 'Amount' => null, 'Base' => null];
		$amount = floatval($row['Value']);
		if ($table['IsNormalized'])
			return ['Value' => ResolvedValue::ResolveRatio($amount, $row['Total'], $table['Scale']), 'Amount' => $amount,
				'Base' => floatval($row['Total'])];
		return ['Value' => $amount, 'Amount' => $amount, 'Base' => null];
	}

	private function FillCategories(array $table, $variable, array $items, array $rows, array $total) : array
	{
		$positions = [];
		foreach ($variable->ValueLabels as $label)
		{
			$positions[$label->Id] = count($table['Categories']);
			$table['Categories'][] = ['Caption' => $label->Name, 'Color' => $label->FillColor];
		}
		$empty = array_fill(0, count($table['Categories']), 0.0);
		$counts = [];
		foreach ($rows as $row)
		{
			if (!array_key_exists($row['ItemId'], $counts))
				$counts[$row['ItemId']] = $empty;
			if (array_key_exists($row['ValueId'], $positions))
				$counts[$row['ItemId']][$positions[$row['ValueId']]] += floatval($row['Value']);
		}
		foreach ($items as $item)
		{
			if (array_key_exists($item['Id'], $counts))
				$table['Rows'][] = array_merge($this->RowHeader($item), ['Counts' => $counts[$item['Id']]]);
		}
		$totals = $empty;
		foreach ($total as $row)
		{
			if (array_key_exists($row['ValueId'], $positions))
				$totals[$positions[$row['ValueId']]] += floatval($row['Value']);
		}
		$table['Total'] = ['Counts' => $totals];
		return $table;
	}
}
