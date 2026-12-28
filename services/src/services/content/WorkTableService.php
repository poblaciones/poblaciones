<?php

namespace helena\services\content;

use helena\classes\Links;
use helena\classes\metrics\ResolvedValue;
use helena\db\content\PublicWorkModel;
use helena\db\content\PlaceCalculationModel;
use helena\db\content\WorkTableModel;
use helena\services\common\BaseService;
use helena\services\frontend\SelectedMetricService;
use helena\services\mcp\McpMapRoute;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Un indicador de una cartografía, desagregado por el primer nivel de lugar (provincias). */
class WorkTableService extends BaseService
{
	private WorkTableModel $model;

	public function GetWorkMetricTable(int $workId, int $metricId, ?int $versionId, ?int $variableId) : array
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
		$ret = [
			'MetricId' => $metricId,
			'Caption' => $selected->Metric->Name,
			'Editions' => $editions,
			'VersionId' => $version->Version->Id,
			'Variables' => $variables,
			'VariableId' => $variable->Id,
			'Source' => $this->Source($sourceWorkId),
			'MapUrl' => Links::GetWorkMetricUrl($workId, McpMapRoute::BuildMetric($metricId, $versionPosition, null, null, false)),
			'Table' => $this->BuildTable($level, $variable),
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

	private function BuildTable($level, $variable) : ?array
	{
		$tableLevel = $this->model->TableLevel();
		if ($tableLevel === null)
			return null;
		$isCategorical = (bool) $variable->IsCategorical;
		$isNormalized = (bool) $variable->HasTotals;
		// Un índice no se puede sumar entre áreas: se muestra el promedio simple y no hay total.
		$isSummable = $isCategorical || $isNormalized || intval($variable->Decimals) === 0 || $variable->IsArea;
		$partition = $this->Partition($level);

		$rows = $this->model->Aggregate($level->Dataset->Table, intval($variable->Id), $partition,
			(new PlaceCalculationModel())->RegionIdsOfBoundary($tableLevel['BoundaryId']), $isCategorical);
		if (count($rows) === 0)
			return null;
		$total = $this->model->Aggregate($level->Dataset->Table, intval($variable->Id), $partition, null, $isCategorical);

		$items = $this->model->ItemsOfLevel(intval($tableLevel['LevelId']));
		$table = ['LevelSlug' => $tableLevel['Slug'], 'LevelCaption' => $tableLevel['Caption'],
			'LevelCaptionPlural' => $tableLevel['CaptionPlural'], 'IsCategorical' => $isCategorical,
			'IsNormalized' => $isNormalized, 'IsSummable' => $isSummable, 'Decimals' => intval($variable->Decimals),
			'Scale' => $this->Scale($variable), 'DataCaption' => $variable->DataCaption,
			'NormalizationCaption' => $variable->NormalizationCaption, 'Categories' => [], 'Rows' => [], 'Total' => null];
		if ($isCategorical)
			return $this->FillCategories($table, $variable, $items, $rows, $total);
		return $this->FillValues($table, $variable, $items, $rows, $total);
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
				$table['Rows'][] = array_merge(['Id' => intval($item['Id']), 'Caption' => $item['Caption']],
					$this->ValueOf($byItem[$item['Id']], $table));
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
				$table['Rows'][] = ['Id' => intval($item['Id']), 'Caption' => $item['Caption'], 'Counts' => $counts[$item['Id']]];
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
