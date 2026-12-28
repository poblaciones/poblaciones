<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Cartografías y delimitaciones públicas, con lo que necesita una tarjeta. */
class PublicWorkModel
{
	// «Indexadas» son las que aparecen en listados. La página de un autor incluye todas las públicas.
	private const PUBLIC_CONDITION = 'wrk_is_private = 0';
	private const INDEXED_CONDITION = 'wrk_is_private = 0 AND wrk_is_indexed = 1';

	private function SelectSql() : string
	{
		return "SELECT wrk_id AS Id, met_title AS Caption, met_authors AS Authors, met_period_caption AS Period,
				met_online_since AS OnlineSince, wrk_is_indexed AS IsIndexed, wrk_image_id IS NOT NULL AS HasImage,
				(SELECT cwi_path FROM content_work_image WHERE cwi_work_id = wrk_id) AS ImagePath,
				(SELECT CONCAT(cvi_cover, '|', cvi_cover_version) FROM content_video_source
					JOIN content_video ON cvi_id = cvw_video_id AND cvi_status = 'P' AND cvi_is_vertical = 0 AND cvi_cover IS NOT NULL
					WHERE cvw_work_id = wrk_id ORDER BY cvi_date DESC LIMIT 1) AS VideoCover,
				(SELECT MIN(mtr_metric_group_id) FROM metric_version JOIN metric ON mtr_id = mvr_metric_id
					WHERE mvr_work_id = wrk_id) AS MetricGroupId
			FROM work JOIN metadata ON met_id = wrk_metadata_id";
	}

	public function ImagePath(int $workId) : ?string
	{
		return App::Db()->fetchScalarNullable("SELECT cwi_path FROM content_work_image WHERE cwi_work_id = ?", [$workId]);
	}

	public function CitationData(int $workId) : ?array
	{
		return App::Db()->fetchAssoc("SELECT met_title AS Caption, met_authors AS Authors, met_publication_date AS PublicationDate
			FROM work JOIN metadata ON met_id = wrk_metadata_id WHERE wrk_id = ?", [$workId]);
	}

	public function Recent(int $limit) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " ORDER BY met_online_since DESC, wrk_id DESC LIMIT " . intval($limit));
		Profiling::EndTimer();
		return $rows;
	}

	public function OfTopic(int $topicId, int $limit) : array
	{
		return App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " AND EXISTS (SELECT 1 FROM metric_version JOIN metric ON mtr_id = mvr_metric_id
				WHERE mvr_work_id = wrk_id AND mtr_metric_group_id = ?)
			ORDER BY met_online_since DESC, wrk_id DESC LIMIT " . intval($limit), [$topicId]);
	}

	/** Indexadas cuyo título contiene todas las palabras. */
	public function SearchByTitle(array $words, int $limit) : array
	{
		$conditions = [self::INDEXED_CONDITION];
		$params = [];
		foreach ($words as $word)
		{
			$conditions[] = "met_title LIKE ?";
			$params[] = '%' . addcslashes($word, '%_\\') . '%';
		}
		return App::Db()->fetchAll($this->SelectSql() . " WHERE " . implode(' AND ', $conditions)
			. " ORDER BY met_online_since DESC LIMIT " . intval($limit), $params);
	}

	/** Autoría de todas las cartografías públicas. */
	public function PublicAuthorships() : array
	{
		return App::Db()->fetchAll("SELECT wrk_id AS Id, met_authors AS Authors, wrk_is_indexed AS IsIndexed
			FROM work JOIN metadata ON met_id = wrk_metadata_id WHERE " . self::PUBLIC_CONDITION . " AND met_authors <> ''");
	}

	public function ByIds(array $workIds) : array
	{
		if (count($workIds) === 0)
			return [];
		return App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::PUBLIC_CONDITION . " AND wrk_id IN ("
			. PlaceModel::Marks($workIds) . ") ORDER BY met_online_since DESC", array_values($workIds));
	}

	public function InstitutionsOfWorks(array $workIds) : array
	{
		if (count($workIds) === 0)
			return [];
		return App::Db()->fetchAll("SELECT wrk_id AS WorkId, ins_id AS Id, ins_caption AS Caption, ins_web AS Web
			FROM work JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			JOIN institution ON ins_id = min_institution_id
			WHERE wrk_id IN (" . PlaceModel::Marks($workIds) . ") ORDER BY min_order", array_values($workIds));
	}

	public function PublicInstitutions() : array
	{
		return App::Db()->fetchAll("SELECT DISTINCT ins_id AS Id, ins_caption AS Caption
			FROM work JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			JOIN institution ON ins_id = min_institution_id WHERE " . self::PUBLIC_CONDITION);
	}

	public function WorksOfInstitutions(array $institutionIds) : array
	{
		if (count($institutionIds) === 0)
			return [];
		$rows = App::Db()->fetchAll("SELECT DISTINCT wrk_id AS Id FROM work
			JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			WHERE " . self::PUBLIC_CONDITION . " AND min_institution_id IN (" . PlaceModel::Marks($institutionIds) . ")",
			array_values($institutionIds));
		return array_column($rows, 'Id');
	}

	public function MetricsOfWorks(array $workIds) : array
	{
		if (count($workIds) === 0)
			return [];
		return App::Db()->fetchAll("SELECT mtr_id AS Id, mtr_caption AS Caption, mvr_work_id AS WorkId
			FROM metric_version JOIN metric ON mtr_id = mvr_metric_id
			WHERE mvr_work_id IN (" . PlaceModel::Marks($workIds) . ") GROUP BY mtr_id, mtr_caption, mvr_work_id
			ORDER BY mtr_caption", array_values($workIds));
	}

	/** Cartografías indexadas con datos de alguno de los años dados. */
	public function OfYears(array $years, int $limit) : array
	{
		if (count($years) === 0)
			return [];
		$conditions = [];
		$params = [];
		foreach ($years as $year)
		{
			$conditions[] = 'mvr_caption LIKE ?';
			$params[] = '%' . $year . '%';
		}
		return App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " AND EXISTS (SELECT 1 FROM metric_version WHERE mvr_work_id = wrk_id AND (" . implode(' OR ', $conditions) . "))
			ORDER BY met_online_since DESC LIMIT " . $limit, $params);
	}

	/** Primer tema de cada cartografía y los años de sus datos. */
	public function TopicAndEditions(int $workId) : array
	{
		return App::Db()->fetchAll("SELECT mtr_metric_group_id AS TopicId, mvr_caption AS Edition
			FROM metric_version JOIN metric ON mtr_id = mvr_metric_id WHERE mvr_work_id = ? ORDER BY mtr_caption", [$workId]);
	}

	public function VideosOfWorks(array $workIds) : array
	{
		if (count($workIds) === 0)
			return [];
		$rows = App::Db()->fetchAll("SELECT DISTINCT cvw_video_id AS Id FROM content_video_source
			WHERE cvw_work_id IN (" . PlaceModel::Marks($workIds) . ")", array_values($workIds));
		return array_column($rows, 'Id');
	}

	public function RecentBoundaries(int $limit) : array
	{
		return App::Db()->fetchAll("SELECT bou_id AS Id, bou_caption AS Caption, MAX(met_online_since) AS OnlineSince
			FROM boundary JOIN boundary_version ON bvr_boundary_id = bou_id JOIN metadata ON met_id = bvr_metadata_id
			WHERE bou_is_private = 0 GROUP BY bou_id, bou_caption ORDER BY OnlineSince DESC LIMIT " . intval($limit));
	}
}
