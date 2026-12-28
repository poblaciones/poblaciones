<?php

namespace helena\services\content;

use helena\classes\App;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

class PageService extends BaseService
{
	public const TYPE_NEWS = 'N';
	public const TYPE_TEXT = 'T';

	private const LIST_COLUMNS = 'cpa_id AS Id, cpa_caption AS Caption, cpa_slug AS Slug, cpa_summary AS Summary,
		cpa_image AS Image, cpa_image_description AS ImageDescription, cpa_date AS Date, cpa_work_id AS WorkId,
		cpa_boundary_id AS BoundaryId, IFNULL(cpa_body, \'\') <> \'\' AS HasArticle';

	public function GetNews() : array
	{
		Profiling::BeginTimer();
		$ret = App::Db()->fetchAll("SELECT " . self::LIST_COLUMNS . " FROM content_page
			WHERE cpa_type = 'N' AND cpa_status = 'P' ORDER BY cpa_date DESC, cpa_id DESC");
		Profiling::EndTimer();
		return $ret;
	}

	public function GetPage(string $type, string $slug) : array
	{
		$page = $this->FindPublished($type, $slug);
		if ($page === null)
			throw new PublicException('La página no está disponible.');
		if ($type === self::TYPE_NEWS)
		{
			$page['Previous'] = $this->Adjacent($page, '<', 'DESC');
			$page['Next'] = $this->Adjacent($page, '>', 'ASC');
		}
		return $page;
	}

	public function FindPublished(string $type, string $slug) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT " . self::LIST_COLUMNS . ", cpa_body AS Body, DATE(cpa_update) AS UpdateDate
			FROM content_page WHERE cpa_type = ? AND cpa_slug = ? AND cpa_status = 'P'", [$type, $slug]);
		Profiling::EndTimer();
		return $result;
	}

	private function Adjacent(array $page, string $comparison, string $direction) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT cpa_caption AS Caption, cpa_slug AS Slug FROM content_page
			WHERE cpa_type = 'N' AND cpa_status = 'P'
				AND (cpa_date $comparison ? OR (cpa_date = ? AND cpa_id $comparison ?))
			ORDER BY cpa_date $direction, cpa_id $direction LIMIT 1", [$page['Date'], $page['Date'], $page['Id']]);
		Profiling::EndTimer();
		return $result;
	}
}
