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
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT cwi_path FROM content_work_image WHERE cwi_work_id = ?", [$workId]);
		Profiling::EndTimer();
		return $result;
	}

	public function CitationData(int $workId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc("SELECT met_title AS Caption, met_authors AS Authors, met_publication_date AS PublicationDate
			FROM work JOIN metadata ON met_id = wrk_metadata_id WHERE wrk_id = ?", [$workId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Recent(int $limit) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " ORDER BY met_online_since DESC, wrk_id DESC LIMIT " . intval($limit));
		Profiling::EndTimer();
		return $rows;
	}

	public function OfTopic(int $topicId, int $limit, int $offset = 0, bool $withVideoFirst = false) : array
	{
		Profiling::BeginTimer();
		$order = "met_online_since DESC, wrk_id DESC";
		if ($withVideoFirst)
			$order = "EXISTS (SELECT 1 FROM content_video_source JOIN content_video ON cvi_id = cvw_video_id
				WHERE cvw_work_id = wrk_id AND cvi_status = 'P') DESC, " . $order;
		$result = App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " AND EXISTS (SELECT 1 FROM metric_version JOIN metric ON mtr_id = mvr_metric_id
				WHERE mvr_work_id = wrk_id AND mtr_metric_group_id = ?)
			ORDER BY " . $order . " LIMIT " . intval($offset) . ", " . intval($limit), [$topicId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Indexadas cuyo título contiene todas las palabras. */
	public function SearchByTitle(array $words, int $limit) : array
	{
		Profiling::BeginTimer();
		$conditions = [self::INDEXED_CONDITION];
		$params = [];
		foreach ($words as $word)
		{
			$conditions[] = "met_title LIKE ?";
			$params[] = '%' . addcslashes($word, '%_\\') . '%';
		}
		$result = App::Db()->fetchAll($this->SelectSql() . " WHERE " . implode(' AND ', $conditions)
			. " ORDER BY met_online_since DESC LIMIT " . intval($limit), $params);
		Profiling::EndTimer();
		return $result;
	}

	/** Autoría de todas las cartografías públicas. */
	public function PublicAuthorships() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT wrk_id AS Id, met_authors AS Authors, wrk_is_indexed AS IsIndexed
			FROM work JOIN metadata ON met_id = wrk_metadata_id WHERE " . self::PUBLIC_CONDITION . " AND met_authors <> ''");
		Profiling::EndTimer();
		return $result;
	}

	public function ByIds(array $workIds) : array
	{
		Profiling::BeginTimer();
		if (count($workIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::PUBLIC_CONDITION . " AND wrk_id IN ("
			. PlaceModel::Marks($workIds) . ") ORDER BY met_online_since DESC", array_values($workIds));
		Profiling::EndTimer();
		return $result;
	}

	public function InstitutionsOfWorks(array $workIds) : array
	{
		Profiling::BeginTimer();
		if (count($workIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT wrk_id AS WorkId, ins_id AS Id, ins_caption AS Caption, ins_web AS Web,
				ins_watermark_id AS ImageId
			FROM work JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			JOIN institution ON ins_id = min_institution_id
			WHERE wrk_id IN (" . PlaceModel::Marks($workIds) . ") ORDER BY min_order", array_values($workIds));
		Profiling::EndTimer();
		return $result;
	}

	public function PublicInstitutions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT DISTINCT ins_id AS Id, ins_caption AS Caption
			FROM work JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			JOIN institution ON ins_id = min_institution_id WHERE " . self::PUBLIC_CONDITION);
		Profiling::EndTimer();
		return $result;
	}

	public function WorksOfInstitutions(array $institutionIds) : array
	{
		Profiling::BeginTimer();
		if (count($institutionIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$rows = App::Db()->fetchAll("SELECT DISTINCT wrk_id AS Id FROM work
			JOIN metadata_institution ON min_metadata_id = wrk_metadata_id
			WHERE " . self::PUBLIC_CONDITION . " AND min_institution_id IN (" . PlaceModel::Marks($institutionIds) . ")",
			array_values($institutionIds));
		$result = array_column($rows, 'Id');
		Profiling::EndTimer();
		return $result;
	}

	public function MetricsOfWorks(array $workIds) : array
	{
		Profiling::BeginTimer();
		if (count($workIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT mtr_id AS Id, mtr_caption AS Caption, mvr_work_id AS WorkId
			FROM metric_version JOIN metric ON mtr_id = mvr_metric_id
			WHERE mvr_work_id IN (" . PlaceModel::Marks($workIds) . ") GROUP BY mtr_id, mtr_caption, mvr_work_id
			ORDER BY mtr_caption", array_values($workIds));
		Profiling::EndTimer();
		return $result;
	}

	/** Cartografías indexadas con datos de alguno de los años dados. */
	public function OfYears(array $years, int $limit) : array
	{
		Profiling::BeginTimer();
		if (count($years) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$conditions = [];
		$params = [];
		foreach ($years as $year)
		{
			$conditions[] = 'mvr_caption LIKE ?';
			$params[] = '%' . $year . '%';
		}
		$result = App::Db()->fetchAll($this->SelectSql() . " WHERE " . self::INDEXED_CONDITION
			. " AND EXISTS (SELECT 1 FROM metric_version WHERE mvr_work_id = wrk_id AND (" . implode(' OR ', $conditions) . "))
			ORDER BY met_online_since DESC LIMIT " . $limit, $params);
		Profiling::EndTimer();
		return $result;
	}

	/** Primer tema de cada cartografía y los años de sus datos. */
	public function TopicAndEditions(int $workId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT mtr_metric_group_id AS TopicId, mvr_caption AS Edition
			FROM metric_version JOIN metric ON mtr_id = mvr_metric_id WHERE mvr_work_id = ? ORDER BY mtr_caption", [$workId]);
		Profiling::EndTimer();
		return $result;
	}

	public function VideosOfWorks(array $workIds) : array
	{
		Profiling::BeginTimer();
		if (count($workIds) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$rows = App::Db()->fetchAll("SELECT DISTINCT cvw_video_id AS Id FROM content_video_source
			WHERE cvw_work_id IN (" . PlaceModel::Marks($workIds) . ")", array_values($workIds));
		$result = array_column($rows, 'Id');
		Profiling::EndTimer();
		return $result;
	}

	public function RecentBoundaries(int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT bou_id AS Id, bou_caption AS Caption, MAX(met_online_since) AS OnlineSince
			FROM boundary JOIN boundary_version ON bvr_boundary_id = bou_id JOIN metadata ON met_id = bvr_metadata_id
			WHERE bou_is_private = 0 GROUP BY bou_id, bou_caption ORDER BY OnlineSince DESC LIMIT " . intval($limit));
		Profiling::EndTimer();
		return $result;
	}
}
