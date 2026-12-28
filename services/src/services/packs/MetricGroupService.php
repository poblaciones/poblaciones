<?php

namespace helena\services\packs;

use helena\classes\App;
use helena\services\common\BaseService;
use helena\entities\backoffice as entities;
use helena\services\content\Slug;
use minga\framework\Profiling;
use minga\framework\PublicException;
use helena\services\backoffice\publish\CacheManager;

class MetricGroupService extends BaseService
{
	public function GetNewMetricGroup()
	{
		$entity = new entities\MetricGroup();
		return $entity;
	}

	public function GetMetricGroups()
	{
		Profiling::BeginTimer();
		$ret = App::Orm()->findAll(entities\MetricGroup::class, array('Caption' => 'ASC'));
		Profiling::EndTimer();
		return $ret;
	}

	public function UpdateMetricGroup($metricGroup)
	{
		Profiling::BeginTimer();
		$this->PrepareSiteFields($metricGroup);
		App::Orm()->Save($metricGroup);
		$cacheManager = new CacheManager();
		$cacheManager->CleanMetricGroupsMetadataCache();
		Profiling::EndTimer();
		return self::OK;
	}

	/** Los campos vacíos se guardan nulos: la dirección es única y un tema sin dirección no se muestra en el sitio. */
	private function PrepareSiteFields(entities\MetricGroup $metricGroup) : void
	{
		$shortCaption = trim((string) $metricGroup->getShortCaption());
		if ($shortCaption === '')
			$shortCaption = null;
		$metricGroup->setShortCaption($shortCaption);

		$slug = Slug::FromCaption((string) $metricGroup->getSlug(), 60);
		if ($slug === '')
			$slug = null;
		else
			$this->CheckSlugIsFree($slug, $metricGroup->getId());
		$metricGroup->setSlug($slug);

		if ($metricGroup->getPalette() === '')
			$metricGroup->setPalette(null);
	}

	private function CheckSlugIsFree(string $slug, $metricGroupId) : void
	{
		$other = App::Db()->fetchScalarNullable("SELECT lgr_caption FROM metric_group WHERE lgr_slug = ? AND lgr_id <> ?",
			[$slug, intval($metricGroupId)]);
		if ($other !== null)
			throw new PublicException('La dirección «' . $slug . '» ya la usa la categoría «' . $other . '».');
	}

	public function DeleteMetricGroup($metricGroup)
	{
		Profiling::BeginTimer();
		App::Orm()->delete($metricGroup);
		$cacheManager = new CacheManager();
		$cacheManager->CleanMetricGroupsMetadataCache();
		Profiling::EndTimer();
		return self::OK;
	}
}
