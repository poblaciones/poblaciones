<?php

namespace helena\services\backoffice\summarize;

use helena\classes\App;
use helena\entities\backoffice as entities;
use helena\services\backoffice\MetricService;
use minga\framework\PublicException;

class SummarizeIndicators
{
	const QUANTITY_CAPTION = 'Cantidad';
	const QUANTITY_SCALE = 100000;
	const POPULATION = 'P';

	// $quantityColumnId: columna con la cantidad de registros agrupados, o 0 si el dataset no la tiene.
	// $quantityCaption: nombre del indicador de cantidad, el del dataset de origen.
	public function Add($datasetId, $quantityColumnId, $addDefaultCount, $quantityCaption, $sourceDatasetId)
	{
		$dataset = App::Orm()->find(entities\DraftDataset::class, $datasetId);
		if ($dataset === null)
			throw new PublicException('Dataset no encontrado.');
		$metricService = new MetricService();
		$versionCaption = $this->GetSharedVersionCaption($sourceDatasetId);
		if ($quantityColumnId > 0)
		{
			$this->CreateQuantityIndicator($dataset, $quantityColumnId, $quantityCaption, $versionCaption, $metricService);
		}
		if ($addDefaultCount)
		{
			$metricService->CreateDefaultMetric($dataset, $dataset->getCaption(), $versionCaption);
		}
	}

	// Si todos los indicadores del dataset de origen tienen la misma edición, se usa esa; si no, null (año actual).
	private function GetSharedVersionCaption($sourceDatasetId)
	{
		$sql = "SELECT DISTINCT mvr_caption FROM draft_metric_version_level
							JOIN draft_metric_version ON mvr_id = mvl_metric_version_id WHERE mvl_dataset_id = ?";
		$captions = App::Db()->fetchAll($sql, array($sourceDatasetId));
		if (sizeof($captions) === 1)
		{
			return $captions[0]['mvr_caption'];
		}
		return null;
	}

	// Cantidad de registros cada 100 mil habitantes del área.
	private function CreateQuantityIndicator($dataset, $quantityColumnId, $quantityCaption, $versionCaption, $metricService)
	{
		$column = App::Orm()->find(entities\DraftDatasetColumn::class, $quantityColumnId);
		if ($column === null || $column->getDataset()->getId() !== $dataset->getId())
			throw new PublicException('La variable de cantidad no pertenece al dataset.');

		$variable = $metricService->GetNewVariable();
		$variable->setIsDefault(true);
		$variable->setCaption(self::QUANTITY_CAPTION);
		$variable->setData('O');
		$variable->setDataColumn($column);
		$variable->setNormalization(self::POPULATION);
		$variable->setNormalizationScale(self::QUANTITY_SCALE);
		$metricService->CreateMetricByVariable($dataset, $quantityCaption, $variable, $versionCaption);
	}
}
