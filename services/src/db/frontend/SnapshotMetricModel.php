<?php

namespace helena\db\frontend;

use helena\classes\App;
use helena\classes\Account;
use minga\framework\Profiling;
use minga\framework\Str;
use minga\framework\Context;
use helena\services\backoffice\publish\PublishDataTables;

class SnapshotMetricModel extends BaseModel
{
	public function __construct()
	{
		$this->tableName = '';
		$this->idField = '';
		$this->captionField = '';
	}

	public function GetMetric($metricId)
	{
		Profiling::BeginTimer();

		App::Db()->PrepareGroupConcat();

		$sql = $this->GetMetricViewQuery();
		$item = App::Db()->fetchAssoc($sql, array($metricId));

		Profiling::EndTimer();
		return $item;
	}
	private function GetMetricViewQuery($getAllPublicData = false, $onlyUserWorks = false, $onlyOneWork = false)
	{
		if ($onlyOneWork)
		{
			$where = "WHERE mvw_work_id = ? ";
			$having = "";
			$orderBy = "ORDER BY myv_metric_caption ";
		}
		else if ($onlyUserWorks)
		{
			// Solo versiones de cartografías del usuario, sin importar su tipo, privacidad ni indexación.
			$where = "WHERE mvw_work_id IN (SELECT " . PublishDataTables::ShardifiedDb('wkp_work_id') . " FROM draft_work_permission WHERE wkp_user_id = ?) ";
			$having = "";
			$orderBy = "ORDER BY myv_metric_caption ";
		}
		else if ($getAllPublicData)
		{
			$where = "WHERE mvw_work_is_private = 0 and mvw_work_is_indexed = 1 ";
			$having = "HAVING SUM(case when mvw_work_type = 'P' then 1 else 0 end) > 0 AND myv_metric_group_id IS NOT NULL ";
			$orderBy = "ORDER BY myv_metric_group_id, myv_metric_provider_id, myv_metric_caption ";
		}
		else
		{
			$where = "WHERE mvw_metric_id = ? ";
			$having = "";
			$orderBy = "";
		}
		$sql = "SELECT	mvw_metric_id myv_metric_id, mvw_metric_revision myv_metric_revision, mvw_metric_tag myv_metric_tag, mvw_metric_icon myv_metric_icon, mvw_metric_keywords myv_metric_keywords,
										MIN(mvw_metric_caption) myv_metric_caption,
										MAX(mvw_metric_revision) myv_metric_revision,
										MIN(mvw_metric_group_id) myv_metric_group_id,
										MIN(mvw_metric_provider_id) myv_metric_provider_id,
										GROUP_CONCAT(mvw_work_id ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_work_ids,
										GROUP_CONCAT(mvw_level ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_level,
										GROUP_CONCAT(mvw_variable_captions ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_variable_captions,
										GROUP_CONCAT(mvw_work_caption ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_work_captions,
										GROUP_CONCAT(mvw_work_is_private ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_work_is_private,
										GROUP_CONCAT(mvw_work_is_indexed ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_work_is_indexed,
										GROUP_CONCAT(mvw_metric_version_id ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_version_ids,
										GROUP_CONCAT(mvw_caption ORDER BY mvw_caption, mvw_metric_version_id SEPARATOR '\t') myv_version_captions
									FROM snapshot_metric_version
									" . $where . "
									group by mvw_metric_id, mvw_metric_revision, mvw_metric_tag, mvw_metric_icon, mvw_metric_keywords " .
									$having .
									$orderBy;
		return $sql;
	}

	public function GetFabMetricSnapshot()
	{
		Profiling::BeginTimer();

		App::Db()->PrepareGroupConcat();
		$sql = $this->GetMetricViewQuery(true);
		$ret = App::Db()->fetchAll($sql);

		Profiling::EndTimer();
		return $ret;
	}


	public function GetUserMetricSnapshot(int $userId): array
	{
		Profiling::BeginTimer();

		App::Db()->PrepareGroupConcat();
		$sql = $this->GetMetricViewQuery(false, true);
		$ret = App::Db()->fetchAll($sql, array($userId));

		Profiling::EndTimer();
		return $ret;
	}

	/**
	 * Indicadores con versiones en una cartografía, limitados a esas versiones. No controla el acceso.
	 */
	public function GetWorkMetricSnapshot(int $workId): array
	{
		Profiling::BeginTimer();

		App::Db()->PrepareGroupConcat();
		$sql = $this->GetMetricViewQuery(false, false, true);
		$ret = App::Db()->fetchAll($sql, array($workId));

		Profiling::EndTimer();
		return $ret;
	}

	public function HasVisibleVersions($metricId)
	{
		Profiling::BeginTimer();

		$metricIdShardified = PublishDataTables::Shardified($metricId);
		$sql = "SELECT COUNT(*)
							FROM snapshot_metric_version
							WHERE IsAccessibleWork(?, mvw_work_id, mvw_work_is_indexed, mvw_work_is_private) AND mvw_metric_id = ?";
		$userId = Account::Current()->GetUserIdOrNull();
		$ret = App::Db()->fetchScalarInt($sql, array($userId, $metricIdShardified));

		Profiling::EndTimer();
		return $ret > 0;
	}
}


