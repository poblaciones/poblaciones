<?php

namespace helena\services\studio;

use helena\db\content\UsageModel;
use helena\services\common\BaseService;
use helena\services\content\ContentStatistics;
use minga\framework\PublicException;

class StudioStatisticsService extends BaseService
{
	private const MAX_ROWS = 200;

	/** @param string|null $month «AAAA-MM». Sin mes, el más reciente con uso. */
	public function GetStatistics(?string $month) : array
	{
		$model = new UsageModel();
		$videoTotals = $model->Totals();
		$months = $this->Months($videoTotals);
		if ($month === null && count($months) > 0)
			$month = $months[0]['Month'];
		if ($month !== null && !ContentStatistics::IsMonth($month))
			throw new PublicException('El mes no es válido.');
		$ret = ['Month' => $month, 'Months' => $months, 'Videos' => []];
		if ($month !== null)
			$ret['Videos'] = $model->ByMonth($month);
		return $ret + (new UsageSummary($month, self::MAX_ROWS))->Sections();
	}

	private function Months(array $videoTotals) : array
	{
		$months = ContentStatistics::Months();
		foreach ($videoTotals as $total)
			$months[] = $total['Month'];
		$months = array_values(array_unique($months));
		rsort($months);
		$ret = [];
		foreach ($months as $month)
			$ret[] = ['Month' => $month];
		return $ret;
	}
}
