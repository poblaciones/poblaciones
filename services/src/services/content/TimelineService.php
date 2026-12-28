<?php

namespace helena\services\content;

use helena\classes\App;
use helena\db\content\PublicWorkModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;

/** Las series son los indicadores publicados; sus ediciones, los años en que hay datos. */
class TimelineService extends BaseService
{
	private const YEAR_PATTERN = '/\b(1[5-9]\d\d|20\d\d)\b/';

	public function GetTimeline() : array
	{
		Profiling::BeginTimer();
		$series = $this->Series();
		$workIds = [];
		$years = [];
		foreach ($series as $item)
		{
			foreach ($item['Editions'] as $edition)
			{
				$workIds[$edition['WorkId']] = true;
				$years[$edition['Year']] = true;
			}
		}
		$years = array_keys($years);
		sort($years);
		$works = WorkCards::Build((new PublicWorkModel())->ByIds(array_keys($workIds)));
		$ret = ['Years' => $years, 'Series' => $series, 'Works' => $works];
		Profiling::EndTimer();
		return $ret;
	}

	private function Series() : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT mtr_id AS MetricId, mtr_caption AS Caption, lgr_caption AS Topic,
				lgr_palette AS Palette, mvr_caption AS Edition, mvr_work_id AS WorkId
			FROM metric_version
			JOIN metric ON mtr_id = mvr_metric_id
			JOIN work ON wrk_id = mvr_work_id AND wrk_is_private = 0 AND wrk_is_indexed = 1
			LEFT JOIN metric_group ON lgr_id = mtr_metric_group_id
			ORDER BY mtr_caption, mtr_id, mvr_caption");
		$series = [];
		foreach ($rows as $row)
		{
			$year = self::YearOf($row['Edition']);
			if ($year !== null)
			{
				$id = intval($row['MetricId']);
				if (!array_key_exists($id, $series))
					$series[$id] = ['Id' => $id, 'Caption' => $row['Caption'], 'Topic' => $row['Topic'],
						'Palette' => $row['Palette'], 'Editions' => []];
				$series[$id]['Editions'][] = ['Year' => $year, 'WorkId' => intval($row['WorkId'])];
			}
		}
		$result = array_values($series);
		Profiling::EndTimer();
		return $result;
	}

	/** De una edición como «2001» o «2015-2020» se toma el último año. */
	public static function YearOf(string $edition) : ?int
	{
		if (preg_match_all(self::YEAR_PATTERN, $edition, $matches) === 0)
			return null;
		return intval(end($matches[1]));
	}
}
