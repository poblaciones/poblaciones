<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

class BoundaryPageModel
{
	public function Boundary(int $boundaryId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT bou_id AS Id, bou_caption AS Caption, bgr_caption AS GroupCaption
			FROM boundary JOIN boundary_group ON bgr_id = bou_group_id WHERE bou_id = ?", [$boundaryId]);
		Profiling::EndTimer();
		return $result;
	}

	/** De la más reciente a la más antigua. */
	public function Versions(int $boundaryId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT bvr_id AS Id, bvr_caption AS Caption, met_id AS MetadataId, met_title AS MetadataCaption,
				met_abstract AS Abstract, met_authors AS Authors,
				met_publication_date AS PublicationDate
			FROM boundary_version LEFT JOIN metadata ON met_id = bvr_metadata_id
			WHERE bvr_boundary_id = ? ORDER BY bvr_caption DESC, bvr_id DESC", [$boundaryId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Items(int $versionId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT biw_clipping_region_item_id AS Id, biw_caption AS Caption, biw_code AS Code,
				biw_area_m2 AS Area, cpc_population AS Population, cpc_has_page AS HasPage
			FROM snapshot_boundary_version_item
			LEFT JOIN content_place ON cpc_clipping_region_item_id = biw_clipping_region_item_id
			WHERE biw_boundary_version_id = ? ORDER BY biw_caption", [$versionId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Shapes(int $versionId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT ST_AsText(biw_geometry_r1) FROM snapshot_boundary_version_item
			WHERE biw_boundary_version_id = ?", [$versionId]);
		Profiling::EndTimer();
		return $result;
	}
}
