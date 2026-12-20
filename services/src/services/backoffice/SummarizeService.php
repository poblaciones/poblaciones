<?php

namespace helena\services\backoffice;

use helena\services\common\BaseService;
use helena\services\backoffice\summarize\DatasetSummarizer;
use helena\services\backoffice\summarize\SummarizeIndicators;
use helena\services\backoffice\summarize\SummarizeStateBag;
use minga\framework\PublicException;

class SummarizeService extends BaseService
{
	const STEP_CREATE = 0;
	const STEP_LOCATE = 1;
	const STEP_AGGREGATE = 2;
	const STEP_PUBLISH = 3;
	const TOTAL_STEPS = 4;

	private $state = null;

	// $sumColumnIdsCsv: ids de columnas separados por coma.
	public function StartSummarize($datasetId, $sumColumnIdsCsv, $geographyId, $includeQuantity)
	{
		$sumColumnIds = DatasetSummarizer::ParseColumnIds($sumColumnIdsCsv);
		$summarizer = new DatasetSummarizer();
		$summarizer->ValidateRequest($datasetId, $sumColumnIds, $geographyId, $includeQuantity);

		$this->state = SummarizeStateBag::Create($datasetId, $sumColumnIds, $geographyId, $includeQuantity ? 1 : 0);
		$this->state->SetTotalSteps(self::TOTAL_STEPS);
		$this->state->SetProgressLabel('Creando dataset');
		return $this->state->ReturnState(false);
	}

	public function StepSummarize($key)
	{
		$this->state = new SummarizeStateBag();
		$this->state->LoadFromKey($key);
		$summarizer = new DatasetSummarizer($this->state);

		switch($this->state->Step())
		{
			case self::STEP_CREATE:
				$summarizer->CreateDataset();
				if ($summarizer->NeedsLocating())
				{
					$this->state->NextStep('Ubicando registros');
				}
				else
				{
					$this->state->SetStep(self::STEP_AGGREGATE, 'Agrupando datos');
				}
				return $this->state->ReturnState(false);
			case self::STEP_LOCATE:
				$done = $summarizer->LocateRows();
				if ($done)
				{
					$this->state->NextStep('Agrupando datos');
				}
				return $this->state->ReturnState(false);
			case self::STEP_AGGREGATE:
				$summarizer->AggregateRows();
				$this->state->NextStep('Completando');
				return $this->state->ReturnState(false);
			case self::STEP_PUBLISH:
				$result = $summarizer->PublishTable();
				$this->state->SetResult(json_encode($result));
				return $this->state->ReturnState(true);
			default:
				throw new PublicException('Paso inválido.');
		}
	}

	public function AddSummarizeIndicators($datasetId, $quantityColumnId, $addDefaultCount, $quantityCaption, $sourceDatasetId)
	{
		$indicators = new SummarizeIndicators();
		$indicators->Add($datasetId, $quantityColumnId, $addDefaultCount, $quantityCaption, $sourceDatasetId);
		return array('Result' => self::OK);
	}
}
