<?php

namespace helena\services\content\slides;

use helena\db\content\PlaceCalculationModel;
use helena\db\content\SlideFactsModel;
use helena\db\content\SlideModel;
use helena\db\content\WorkTableModel;
use helena\services\backoffice\publish\snapshots\MergeSnapshotsByDatasetModel;

/** Lee de las tablas publicadas lo que el generador necesita de cada variable. */
class IndicatorFactsReader
{
	private const MAX_POINTS = 1200;

	private SlideFactsModel $model;
	private WorkTableModel $tableModel;

	public function __construct()
	{
		$this->model = new SlideFactsModel();
		$this->tableModel = new WorkTableModel();
	}

	/** @return IndicatorFacts[][] las variables de cada indicador, la principal primero */
	public function ForWork(int $workId) : array
	{
		$metrics = [];
		foreach ($this->model->LatestVersionsOfWork($workId) as $version)
		{
			$variables = $this->ForVersion($workId, $version);
			if (count($variables) > 0)
				$metrics[] = $variables;
		}
		return $metrics;
	}

	private function ForVersion(int $workId, array $version) : array
	{
		$level = $this->model->DetailLevel(intval($version['VersionId']));
		if ($level === null)
			return [];
		$partition = null;
		if (intval($level['PartitionMandatory']) === 1)
			$partition = $this->model->FirstPartition($level['DatasetTable']);
		$previous = $this->PreviousEdition($version, $level);
		$texts = (new SlideModel())->VariableTexts();
		$ret = [];
		foreach ($this->model->Variables(intval($level['LevelId'])) as $variable)
		{
			$facts = $this->Base($workId, $version, $level, $variable);
			$this->AddTotals($facts, $level, $partition);
			$this->AddRegions($facts, $level, $partition);
			$this->AddPrevious($facts, $previous);
			$this->AddTerritory($facts, $level);
			$facts->Text = $texts[$facts->VariableId] ?? null;
			$ret[] = $facts;
		}
		$this->AddSiblings($ret);
		return $ret;
	}

	private function Base(int $workId, array $version, array $level, array $variable) : IndicatorFacts
	{
		$facts = new IndicatorFacts();
		$facts->WorkId = $workId;
		$facts->MetricId = intval($version['MetricId']);
		$facts->MetricName = $version['MetricName'];
		$facts->VersionId = intval($version['VersionId']);
		$facts->Edition = $version['Edition'];
		$facts->LevelId = intval($level['LevelId']);
		$facts->DatasetType = $level['DatasetType'];
		$facts->VariableId = intval($variable['Id']);
		$facts->VariableName = $variable['Name'];
		$facts->IsNormalized = $variable['Normalization'] !== null;
		if ($variable['Scale'] !== null)
			$facts->Scale = floatval($variable['Scale']);
		$facts->IsCategorical = $variable['CutMode'] === 'V';
		$facts->Decimals = intval($variable['Decimals']);
		return $facts;
	}

	private function AddTotals(IndicatorFacts $facts, array $level, ?int $partition) : void
	{
		$rows = $this->tableModel->Aggregate($level['DatasetTable'], $facts->VariableId, $partition, null, $facts->IsCategorical);
		$byCategory = [];
		foreach ($rows as $row)
		{
			$facts->Value += floatval($row['Value']);
			$facts->Base += floatval($row['Total']);
			$facts->Records += intval($row['Elements']);
			if ($facts->IsCategorical)
				$byCategory[$row['ValueId']] = $row;
		}
		if (!$facts->IsCategorical)
			return;
		foreach ($this->model->ValueLabels($facts->VariableId) as $label)
		{
			$row = $byCategory[$label['Id']] ?? ['Value' => 0, 'Elements' => 0];
			$facts->Categories[] = ['Caption' => $label['Caption'], 'Color' => $label['Color'],
				'Value' => floatval($row['Value']), 'Records' => intval($row['Elements'])];
		}
	}

	private function AddRegions(IndicatorFacts $facts, array $level, ?int $partition) : void
	{
		$tableLevel = $this->tableModel->TableLevel();
		if ($facts->IsCategorical || $tableLevel === null)
			return;
		$regionIds = (new PlaceCalculationModel())->RegionIdsOfBoundary($tableLevel['BoundaryId']);
		$byItem = [];
		foreach ($this->tableModel->Aggregate($level['DatasetTable'], $facts->VariableId, $partition, $regionIds, false) as $row)
			$byItem[$row['ItemId']] = $row;
		foreach ($this->tableModel->ItemsOfLevel(intval($tableLevel['LevelId'])) as $item)
		{
			$row = $byItem[$item['Id']] ?? null;
			$region = ['Id' => intval($item['Id']), 'Caption' => $item['Caption'], 'Value' => null, 'Base' => null];
			if ($row !== null)
			{
				$region['Value'] = floatval($row['Value']);
				$region['Base'] = floatval($row['Total']);
			}
			$facts->Regions[] = $region;
		}
	}

	/** La edición anterior y sus variables comparables, o null. */
	private function PreviousEdition(array $version, array $level) : ?array
	{
		$previous = $this->model->PreviousVersions(intval($version['MetricId']), $version['Edition']);
		if (count($previous) === 0)
			return null;
		$previousLevel = $this->model->DetailLevel(intval($previous[0]['VersionId']));
		if ($previousLevel === null || !$this->CanCompare($level, $previousLevel))
			return null;
		$pairs = (new MergeSnapshotsByDatasetModel())->GetComparableVariables(intval($level['DatasetId']),
			intval($previousLevel['DatasetId']), false, intval($version['MetricId']));
		$variableIds = [];
		foreach ($pairs as $pair)
			$variableIds[$pair[0]->Id()] = $pair[1]->Id();
		return ['Edition' => $previous[0]['Edition'], 'Level' => $previousLevel, 'VariableIds' => $variableIds];
	}

	// Las ubicaciones y las zonas se vinculan por código; las geografías estándar, por equivalencias.
	private function CanCompare(array $level, array $previousLevel) : bool
	{
		if ($level['DatasetType'] === IndicatorFacts::DATASET_AREAS)
			return $previousLevel['DatasetType'] === IndicatorFacts::DATASET_AREAS
				&& MergeSnapshotsByDatasetModel::HasGeographyRelation($level['GeographyId'], $previousLevel['GeographyId']);
		return intval($level['HasCode']) === 1 && intval($previousLevel['HasCode']) === 1;
	}

	private function AddPrevious(IndicatorFacts $facts, ?array $previous) : void
	{
		if ($previous === null || $facts->IsCategorical || !array_key_exists($facts->VariableId, $previous['VariableIds']))
			return;
		$variableId = $previous['VariableIds'][$facts->VariableId];
		$rows = $this->tableModel->Aggregate($previous['Level']['DatasetTable'], $variableId, null, null, false);
		$facts->Previous = ['Edition' => $previous['Edition'], 'Value' => floatval($rows[0]['Value']),
			'Records' => intval($rows[0]['Elements']), 'IsComparable' => true];
	}

	private function AddTerritory(IndicatorFacts $facts, array $level) : void
	{
		$grouping = $this->model->GroupingLevel();
		if ($facts->DatasetType !== IndicatorFacts::DATASET_LOCATIONS || $grouping === null)
			return;
		$regionIds = (new PlaceCalculationModel())->RegionIdsOfBoundary($grouping['BoundaryId']);
		$largest = $this->model->LargestItem($level['DatasetTable'], $regionIds);
		if ($largest === null)
			return;
		$points = [];
		foreach ($this->model->Points($level['DatasetTable'], intval($largest['ItemId']), intval($largest['Total']), self::MAX_POINTS) as $point)
			$points[] = [round(floatval($point['X']), 4), round(floatval($point['Y']), 4)];
		$facts->Territory = ['Caption' => $this->model->ItemCaption(intval($largest['ItemId'])),
			'Count' => intval($largest['Total']), 'Points' => $points];
	}

	/** @param IndicatorFacts[] $variables */
	private function AddSiblings(array $variables) : void
	{
		foreach ($variables as $facts)
		{
			foreach ($variables as $other)
			{
				if ($other !== $facts && !$other->IsCategorical)
					$facts->Siblings[] = ['Name' => $other->VariableName, 'Value' => $other->Value];
			}
		}
	}
}
