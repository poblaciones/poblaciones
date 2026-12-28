<?php

namespace helena\services\studio;

use helena\db\content\UsageModel;
use helena\services\common\BaseService;
use minga\framework\PublicException;

class StudioStatisticsService extends BaseService
{
	/** @param string|null $month «AAAA-MM». Sin mes, el más reciente con uso. */
	public function GetVideoUsage(?string $month) : array
	{
		$model = new UsageModel();
		$totals = $model->Totals();
		if ($month === null && count($totals) > 0)
			$month = $totals[0]['Month'];
		if ($month === null)
			return ['Month' => null, 'Months' => [], 'Videos' => []];
		if (preg_match('/^\d{4}-\d{2}$/D', $month) !== 1)
			throw new PublicException('El mes no es válido.');
		return ['Month' => $month, 'Months' => $totals, 'Videos' => $model->ByMonth($month)];
	}
}
