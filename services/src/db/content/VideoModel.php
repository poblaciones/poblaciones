<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

class VideoModel
{
	private const COLUMNS = ['cvi_video_type_id', 'cvi_long_video_id', 'cvi_caption', 'cvi_slug', 'cvi_summary', 'cvi_description',
		'cvi_credits', 'cvi_status',
		'cvi_date', 'cvi_is_vertical', 'cvi_duration_seconds', 'cvi_width', 'cvi_height', 'cvi_file', 'cvi_file_version',
		'cvi_file_bytes', 'cvi_cover', 'cvi_cover_version', 'cvi_youtube_id', 'cvi_source', 'cvi_user_id',
		'cvi_key', 'cvi_long_video_key', 'cvi_social', 'cvi_subtitles'];

	// Los textos largos solo se leen al pedir un video, no en los listados.
	private const LONG_TEXTS = 'cvi_description AS Description, cvi_credits AS Credits,';

	private const PRODUCTION_KEYS = 'cvi_key AS `Key`, cvi_long_video_key AS LongVideoKey,';

	private function SelectSql(string $extraColumns = '') : string
	{
		return "SELECT $extraColumns cvi_id AS Id, cvi_video_type_id AS TypeId, cvt_caption AS TypeCaption, cvt_slug AS TypeSlug,
					cvt_file_prefix AS FilePrefix,
					(SELECT long_video.cvi_slug FROM content_video AS long_video
						WHERE long_video.cvi_id = content_video.cvi_long_video_id AND long_video.cvi_status = 'P') AS LongSlug,
					cvi_long_video_id AS LongVideoId, cvi_caption AS Caption, cvi_slug AS Slug, cvi_summary AS Summary,
					cvi_status AS Status, cvi_date AS Date, cvi_is_vertical AS IsVertical, cvi_duration_seconds AS DurationSeconds,
					cvi_width AS Width, cvi_height AS Height, cvi_file AS File, cvi_file_version AS FileVersion,
					cvi_file_bytes AS FileBytes, cvi_cover AS Cover, cvi_cover_version AS CoverVersion,
					cvi_youtube_id AS YoutubeId, cvi_source AS Source,
					(SELECT GROUP_CONCAT(lgr_caption ORDER BY cvp_order SEPARATOR ', ')
						FROM content_video_topic JOIN metric_group ON lgr_id = cvp_metric_group_id WHERE cvp_video_id = cvi_id) AS Topics
				FROM content_video JOIN content_video_type ON cvt_id = cvi_video_type_id";
	}

	public function All() : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql(self::PRODUCTION_KEYS) . " ORDER BY cvi_date DESC, cvi_id DESC");
		Profiling::EndTimer();
		return $rows;
	}

	public function Find(int $videoId) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc($this->SelectSql(self::LONG_TEXTS) . " WHERE cvi_id = ?", [$videoId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Lo que solo usa studio: claves de producción, textos para redes y subtítulos, ya decodificados. */
	public function ProductionData(int $videoId) : array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc("SELECT " . self::PRODUCTION_KEYS . " cvi_social AS Social, cvi_subtitles AS Subtitles
			FROM content_video WHERE cvi_id = ?", [$videoId]);
		foreach (['Social', 'Subtitles'] as $property)
		{
			if ($row[$property] !== null)
				$row[$property] = json_decode($row[$property], true, 512, JSON_THROW_ON_ERROR);
		}
		Profiling::EndTimer();
		return $row;
	}

	public function FindPublished(string $slug) : ?array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAssoc($this->SelectSql(self::LONG_TEXTS) . " WHERE cvi_slug = ? AND cvi_status = 'P'", [$slug]);
		Profiling::EndTimer();
		return $result;
	}

	/** Publicados, del más reciente al más antiguo (filtro nulo: no se aplica). Reel con largo: solo si se piden verticales. */
	public function Published(?string $typeSlug, ?string $topicSlug, ?bool $isVertical, int $offset, int $limit) : array
	{
		Profiling::BeginTimer();
		$conditions = ["cvi_status = 'P'"];
		$params = [];
		if ($typeSlug !== null)
		{
			$conditions[] = "cvt_slug = ?";
			$params[] = $typeSlug;
		}
		if ($topicSlug !== null)
		{
			$conditions[] = "EXISTS (SELECT 1 FROM content_video_topic JOIN metric_group ON lgr_id = cvp_metric_group_id
				WHERE cvp_video_id = cvi_id AND lgr_slug = ?)";
			$params[] = $topicSlug;
			// El reel de una cartografía del tema no se ofrece aparte: se ve embebido en ella.
			$conditions[] = "NOT (cvi_is_vertical = 1 AND EXISTS (SELECT 1 FROM content_video_source
				JOIN work ON wrk_id = cvw_work_id AND wrk_is_private = 0 AND wrk_is_indexed = 1
				JOIN metric_version ON mvr_work_id = wrk_id JOIN metric ON mtr_id = mvr_metric_id
				JOIN metric_group ON lgr_id = mtr_metric_group_id
				WHERE cvw_video_id = cvi_id AND lgr_slug = ?))";
			$params[] = $topicSlug;
		}
		if ($isVertical !== null)
		{
			$conditions[] = "cvi_is_vertical = ?";
			$params[] = intval($isVertical);
		}
		if ($isVertical !== true)
		{
			$conditions[] = "NOT (cvi_is_vertical = 1 AND EXISTS (SELECT 1 FROM content_video AS long_video
				WHERE long_video.cvi_id = content_video.cvi_long_video_id AND long_video.cvi_status = 'P'))";
		}
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE " . implode(' AND ', $conditions)
			. " ORDER BY cvi_date DESC, cvi_id DESC LIMIT " . intval($offset) . ", " . intval($limit), $params);
		Profiling::EndTimer();
		return $rows;
	}

	public function PublishedShortsOf(int $longVideoId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll($this->SelectSql() . " WHERE cvi_long_video_id = ? AND cvi_status = 'P' ORDER BY cvi_date", [$longVideoId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Si otro video ya usa ese nombre, con cualquier extensión. $pathWithoutExtension: «reels/nombre». */
	public function FileNameIsTaken(string $pathWithoutExtension, int $exceptVideoId) : bool
	{
		Profiling::BeginTimer();
		$pattern = str_replace('_', '\\_', $pathWithoutExtension) . '.%';
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_video WHERE cvi_id <> ? AND (cvi_file LIKE ? OR cvi_cover LIKE ?)",
			[$exceptVideoId, $pattern, $pattern]) > 0;
		Profiling::EndTimer();
		return $result;
	}

	public function IdsDerivedFrom(int $longVideoId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cvi_id AS Id FROM content_video WHERE cvi_long_video_id = ?", [$longVideoId]);
		$result = array_map('intval', array_column($rows, 'Id'));
		Profiling::EndTimer();
		return $result;
	}

	public function IdsOfType(int $typeId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cvi_id AS Id FROM content_video WHERE cvi_video_type_id = ? ORDER BY cvi_is_vertical, cvi_id", [$typeId]);
		$result = array_map('intval', array_column($rows, 'Id'));
		Profiling::EndTimer();
		return $result;
	}

	public function SlugExists(string $slug, int $exceptVideoId) : bool
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_video WHERE cvi_slug = ? AND cvi_id <> ?",
			[$slug, $exceptVideoId]) > 0;
		Profiling::EndTimer();
		return $result;
	}

	public function TopicIds(int $videoId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cvp_metric_group_id AS Id FROM content_video_topic WHERE cvp_video_id = ? ORDER BY cvp_order", [$videoId]);
		$result = array_map('intval', array_column($rows, 'Id'));
		Profiling::EndTimer();
		return $result;
	}

	public function Sources(int $videoId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvw_work_id AS WorkId, cvw_boundary_id AS BoundaryId, met_title AS WorkCaption,
					bou_caption AS BoundaryCaption
				FROM content_video_source
				LEFT JOIN work ON wrk_id = cvw_work_id
				LEFT JOIN metadata ON met_id = wrk_metadata_id
				LEFT JOIN boundary ON bou_id = cvw_boundary_id
				WHERE cvw_video_id = ? ORDER BY cvw_order, cvw_id", [$videoId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Chapters(int $videoId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvc_second AS Second, cvc_caption AS Caption FROM content_video_chapter
				WHERE cvc_video_id = ? ORDER BY cvc_second", [$videoId]);
		Profiling::EndTimer();
		return $result;
	}

	/** @param array $values columna => valor. Devuelve el id. */
	public function Insert(array $values) : int
	{
		Profiling::BeginTimer();
		$this->CheckColumns($values);
		$columns = implode(', ', array_keys($values));
		$marks = implode(', ', array_fill(0, count($values), '?'));
		App::Db()->exec("INSERT INTO content_video ($columns, cvi_update) VALUES ($marks, NOW())", array_values($values));
		$result = App::Db()->lastInsertId();
		Profiling::EndTimer();
		return $result;
	}

	public function Update(int $videoId, array $values) : void
	{
		Profiling::BeginTimer();
		$this->CheckColumns($values);
		$assignments = [];
		foreach (array_keys($values) as $column)
			$assignments[] = "$column = ?";
		$params = array_values($values);
		$params[] = $videoId;
		App::Db()->exec("UPDATE content_video SET " . implode(', ', $assignments) . ", cvi_update = NOW() WHERE cvi_id = ?", $params);
		Profiling::EndTimer();
	}

	private function CheckColumns(array $values) : void
	{
		$unknown = array_diff(array_keys($values), self::COLUMNS);
		if (count($unknown) > 0)
			throw new \InvalidArgumentException('Columnas desconocidas: ' . implode(', ', $unknown));
	}

	public function ReplaceTopics(int $videoId, array $topicIds) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("DELETE FROM content_video_topic WHERE cvp_video_id = ?", [$videoId]);
		foreach (array_values($topicIds) as $order => $topicId)
			App::Db()->exec("INSERT INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) VALUES (?, ?, ?)",
				[$videoId, $topicId, $order]);
		Profiling::EndTimer();
	}

	public function ReplaceSources(int $videoId, array $sources) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("DELETE FROM content_video_source WHERE cvw_video_id = ?", [$videoId]);
		foreach (array_values($sources) as $order => $source)
			App::Db()->exec("INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_boundary_id, cvw_order) VALUES (?, ?, ?, ?)",
				[$videoId, $source['WorkId'], $source['BoundaryId'], $order]);
		Profiling::EndTimer();
	}

	public function ReplaceChapters(int $videoId, array $chapters) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("DELETE FROM content_video_chapter WHERE cvc_video_id = ?", [$videoId]);
		foreach ($chapters as $chapter)
			App::Db()->exec("INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) VALUES (?, ?, ?)",
				[$videoId, $chapter['Second'], $chapter['Caption']]);
		Profiling::EndTimer();
	}

	public function Delete(int $videoId) : void
	{
		Profiling::BeginTimer();
		App::Db()->exec("UPDATE content_video SET cvi_long_video_id = NULL WHERE cvi_long_video_id = ?", [$videoId]);
		App::Db()->exec("UPDATE content_link SET clk_video_id = NULL WHERE clk_video_id = ?", [$videoId]);
		App::Db()->exec("DELETE FROM content_video WHERE cvi_id = ?", [$videoId]);
		Profiling::EndTimer();
	}
}
