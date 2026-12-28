<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Qué hay publicado y puede ofrecerse a los buscadores. */
class SiteMapModel
{
	public function TextPageSlugs() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT cpa_slug FROM content_page WHERE cpa_type = 'T' AND cpa_status = 'P' ORDER BY cpa_slug");
		Profiling::EndTimer();
		return $result;
	}

	public function NewsSlugs() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT cpa_slug FROM content_page WHERE cpa_type = 'N' AND cpa_status = 'P' ORDER BY cpa_date DESC");
		Profiling::EndTimer();
		return $result;
	}

	public function TopicSlugs() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT lgr_slug FROM metric_group WHERE lgr_slug IS NOT NULL ORDER BY lgr_order, lgr_caption");
		Profiling::EndTimer();
		return $result;
	}

	public function VideoSlugs() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT cvi_slug FROM content_video WHERE cvi_status = 'P' ORDER BY cvi_date DESC");
		Profiling::EndTimer();
		return $result;
	}

	public function IndexedWorkIds() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT wrk_id FROM work WHERE wrk_is_private = 0 AND wrk_is_indexed = 1 ORDER BY wrk_id");
		Profiling::EndTimer();
		return $result;
	}

	public function PublicBoundaryIds() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT bou_id FROM boundary WHERE bou_is_private = 0 ORDER BY bou_id");
		Profiling::EndTimer();
		return $result;
	}

	public function PlaceItemIds() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT cpc_clipping_region_item_id FROM content_place WHERE cpc_has_page = 1 ORDER BY cpc_id");
		Profiling::EndTimer();
		return $result;
	}
}
