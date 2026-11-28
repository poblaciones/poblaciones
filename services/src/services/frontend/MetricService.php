<?php

namespace helena\services\frontend;

use minga\framework\Context;
use minga\framework\Arr;

use helena\caches\MetricGroupsMetadataCache;
use helena\caches\MetricProvidersMetadataCache;
use helena\caches\FabListsCache;
use helena\services\common\BaseService;
use minga\framework\PublicException;

use helena\entities\frontend\metric\LevelNameInfo;
use helena\entities\frontend\metric\VariableNameInfo;

use helena\entities\frontend\metric\MetricVersionInfo;
use helena\entities\frontend\metric\MetricInfo;
use helena\entities\frontend\metric\MetricProviderInfo;
use helena\entities\frontend\metric\MetricGroupInfo;
use helena\db\frontend\MetricGroupModel;
use helena\db\frontend\MetricProviderModel;
use helena\db\frontend\BoundaryModel;
use helena\db\frontend\SnapshotMetricModel;


use helena\classes\App;

class MetricService extends BaseService
{
	public function GetMetricGroups()
	{
		$shard = App::Settings()->Shard()->CurrentShard;
		$data = null;

		if (MetricGroupsMetadataCache::Cache()->HasData($shard, $data))
			return $data;

		$data = $this->CalculateMetricGroups();

		MetricGroupsMetadataCache::Cache()->PutData($shard, $data);
		return $data;
	}
	public function GetMetricProviders()
	{
		$shard = App::Settings()->Shard()->CurrentShard;
		$data = null;

		if (MetricProvidersMetadataCache::Cache()->HasData($shard, $data))
			return $data;

		$data = $this->CalculateMetricProviders();

		MetricProvidersMetadataCache::Cache()->PutData($shard, $data);
		return $data;
	}

	private function CalculateMetricGroups()
	{
		$groupsTable = new MetricGroupModel();
		$groups = $groupsTable->GetMetricGroups();
		$ret = array();
		foreach($groups as $group)
		{
			$groupInfo = new MetricGroupInfo();
			$groupInfo->Fill($group);
			$ret[] = $groupInfo;
		}
		return $ret;
	}

	private function CalculateMetricProviders()
	{
		$providersTable = new MetricProviderModel();
		$providers = $providersTable->GetMetricProviders();
		$ret = array();
		foreach($providers as $provider)
		{
			$providerInfo = new MetricProviderInfo();
			$providerInfo->Fill($provider);
			$ret[] = $providerInfo;
		}
		return $ret;
	}

	public function GetMetric($metricId, $errorOnNotFound = true)
	{
		$model = new SnapshotMetricModel();
		$item = $model->GetMetric($metricId);
		if ($item == null)
		{
			if ($errorOnNotFound)
				throw new PublicException("El indicador no existe en la base de datos.");
			else
				return null;
		}

		return $this->CreateMetric($item);
	}

	public function CreateMetric($item)
	{
		$metric = new MetricInfo();
		$metric->Id = $item['myv_metric_id'];
		$metric->Name = $item['myv_metric_caption'];
		$metric->Tag = $item['myv_metric_tag'];
		$metric->Icon = $item['myv_metric_icon'];
		$metric->Keywords = $item['myv_metric_keywords'];
		$metric->Signature = $item['myv_metric_revision'];
		$metric->MetricGroupId = $item['myv_metric_group_id'];
		$metric->MetricProviderId = $item['myv_metric_provider_id'];
		$metric->Signature = $item['myv_metric_revision'];
		$this->AddVersions($metric, $item);
		return $metric;
	}

	private function AddVersions($metric, $item)
	{

		$ids = explode("\t", $item['myv_version_ids']);
		$captions = explode("\t", $item['myv_version_captions']);
		$workIds = explode("\t", $item['myv_work_ids']);
		$works = explode("\t", $item['myv_work_captions']);
		$levels = explode("\t", $item['myv_level']);
		$variables = explode("\t", $item['myv_variable_captions']);
		if (sizeof($ids) > sizeof($variables)) {
			print_r($ids);
			echo '<p>' . $item['myv_variable_captions'];
			exit;
		}
		$isPrivate = explode("\t", $item['myv_work_is_private']);

		for($n = 0; $n < sizeof($ids); $n++)
		{
			$version = new MetricVersionInfo();
			$version->Id = intval($ids[$n]);
			$version->Name = $captions[$n];
			$version->Work = $works[$n];
			$version->WorkId = intval($workIds[$n]);
			$version->WorkIsPrivate = intval($isPrivate[$n]);

			$this->AddLevels($version, $levels[$n]);
			$this->AddVariables($version, $variables[$n]);

			$metric->Versions[] = $version;
		}
		Arr::SortByField($metric->Versions, 'Name');
	}

	private function AddLevels($version, $levelNames)
	{
		// Cada nivel es «id;nombre»; el nombre puede contener comas, por eso se corta solo antes de un «id;».
		$levels = preg_split('/,(?=\d+;)/', $levelNames);
		foreach($levels as $level)
		{
			$parts = explode(";", $level, 2);
			if (sizeof($parts) === 2) {
				$levelNameInfo = new LevelNameInfo();
				$levelNameInfo->Id = $parts[0];
				$levelNameInfo->Name = $parts[1];
				$version->Levels[] = $levelNameInfo;
			}
		}
	}

	private function AddVariables($version, $variablesNames)
	{
		// Cada variable es «idNivel;nombre»; el nombre puede tener saltos de línea, por eso se corta solo antes de un «id;».
		// La lista llega recortada a un largo máximo: una entrada cortada antes del «;» no tiene nombre y se omite.
		$variables = preg_split('/\n(?=\d+;)/', $variablesNames);
		foreach ($variables as $variable)
		{
			$parts = explode(";", $variable, 2);
			if (sizeof($parts) === 2) {
				$levelId = $parts[0];
				$name = $parts[1];
				$level = Arr::GetItemByProperty($version->Levels, "Id", $levelId);
				if ($level) {
					$var = new VariableNameInfo();
					$var->Name = $name;
					$level->Variables[] = $var;
				}
			}
		}
	}
}
