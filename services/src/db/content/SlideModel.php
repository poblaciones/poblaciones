<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Láminas del inicio, sus turnos por día y los textos de las variables. */
class SlideModel
{
	public const PROPOSED = 'P';
	public const APPROVED = 'A';
	public const REJECTED = 'R';

	/** Lo que hace que una lámina pueda mostrarse: su cartografía indexada o su delimitación pública. */
	private const SHOWABLE = "csl_status = 'A' AND (
		(csl_work_id IS NOT NULL AND EXISTS (SELECT 1 FROM work WHERE wrk_id = csl_work_id AND wrk_is_private = 0 AND wrk_is_indexed = 1))
		OR (csl_boundary_id IS NOT NULL AND EXISTS (SELECT 1 FROM boundary WHERE bou_id = csl_boundary_id AND bou_is_private = 0)))";

	public function Find(int $slideId) : ?array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc("SELECT * FROM content_slide WHERE csl_id = ?", [$slideId]);
		if (!$row)
		{
			Profiling::EndTimer();
			return null;
		}
		Profiling::EndTimer();
		return $row;
	}

	public function IsShowable(int $slideId) : bool
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalar("SELECT COUNT(*) FROM content_slide WHERE csl_id = ? AND " . self::SHOWABLE, [$slideId]) > 0;
		Profiling::EndTimer();
		return $result;
	}

	public function OfWork(int $workId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_work_id = ? ORDER BY csl_id", [$workId]);
		Profiling::EndTimer();
		return $result;
	}

	public function OfMetric(int $metricId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_metric_id = ?", [$metricId]);
		Profiling::EndTimer();
		return $result;
	}

	public function OfBoundary(int $boundaryId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_boundary_id = ? ORDER BY csl_id", [$boundaryId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Insert(array $values) : int
	{
		Profiling::BeginTimer();
		$values['csl_update'] = date('Y-m-d H:i:s');
		$columns = array_keys($values);
		App::Db()->execute("INSERT INTO content_slide (" . implode(', ', $columns) . ")
			VALUES (" . PlaceModel::Marks($columns) . ")", array_values($values));
		$result = intval(App::Db()->lastInsertId());
		Profiling::EndTimer();
		return $result;
	}

	public function Update(int $slideId, array $values) : void
	{
		Profiling::BeginTimer();
		$values['csl_update'] = date('Y-m-d H:i:s');
		$assignments = [];
		foreach (array_keys($values) as $column)
			$assignments[] = $column . ' = ?';
		$params = array_values($values);
		$params[] = $slideId;
		App::Db()->execute("UPDATE content_slide SET " . implode(', ', $assignments) . " WHERE csl_id = ?", $params);
		Profiling::EndTimer();
	}

	public function Delete(int $slideId) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_slide WHERE csl_id = ?", [$slideId]);
		Profiling::EndTimer();
	}

	public function ApprovedQuestions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT csl_id, csl_recipe FROM content_slide WHERE csl_type = 'question' AND "
			. self::SHOWABLE . " ORDER BY csl_id");
		Profiling::EndTimer();
		return $result;
	}

	/** Propuestas y aprobadas, para revisar en studio. */
	public function ForReview(string $status) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT content_slide.*, met_title AS WorkCaption, bou_caption AS BoundaryCaption
			FROM content_slide
			LEFT JOIN work ON wrk_id = csl_work_id
			LEFT JOIN metadata ON met_id = wrk_metadata_id
			LEFT JOIN boundary ON bou_id = csl_boundary_id
			WHERE csl_status = ? ORDER BY csl_update DESC, csl_work_id, csl_id LIMIT 500", [$status]);
		Profiling::EndTimer();
		return $result;
	}

	public function CountByStatus(string $status) : int
	{
		Profiling::BeginTimer();
		$result = intval(App::Db()->fetchScalar("SELECT COUNT(*) FROM content_slide WHERE csl_status = ?", [$status]));
		Profiling::EndTimer();
		return $result;
	}

	/** Las láminas que pueden entrar en el sorteo, con lo que decide el turno. */
	public function Candidates(string $month) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT csl_id AS Id, csl_type AS Type, csl_work_id AS WorkId, csl_boundary_id AS BoundaryId,
				csl_last_shown AS LastShown,
				(SELECT sta_hits FROM statistic WHERE sta_type = 'M' AND sta_element_id = csl_metric_id AND sta_month = ? LIMIT 1) AS Hits,
				(SELECT mtr_metric_group_id FROM metric WHERE mtr_id = IFNULL(csl_metric_id,
					(SELECT MIN(mvr_metric_id) FROM metric_version WHERE mvr_work_id = csl_work_id))) AS TopicId
			FROM content_slide WHERE " . self::SHOWABLE, [$month]);
		Profiling::EndTimer();
		return $result;
	}

	/** Las láminas de un día que siguen pudiendo mostrarse, en orden. */
	public function Day(string $date) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT content_slide.*, csd_order AS DayOrder, csd_is_fixed AS IsFixed
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id
			WHERE csd_date = ? AND " . self::SHOWABLE . " ORDER BY csd_order", [$date]);
		Profiling::EndTimer();
		return $result;
	}

	/** Todo lo guardado de un día, se pueda mostrar o no. */
	public function DayEntries(string $date) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT csd_order AS DayOrder, csd_slide_id AS SlideId, csd_is_fixed AS IsFixed,
				csl_work_id AS WorkId, csl_boundary_id AS BoundaryId
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id
			WHERE csd_date = ? ORDER BY csd_order", [$date]);
		Profiling::EndTimer();
		return $result;
	}

	public function CurrentRound() : int
	{
		Profiling::BeginTimer();
		$result = intval(App::Db()->fetchScalar("SELECT IFNULL(MAX(csd_round), 1) FROM content_slide_day"));
		Profiling::EndTimer();
		return $result;
	}

	/** Cartografías y delimitaciones que ya salieron en la vuelta. */
	public function ShownInRound(int $round) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT DISTINCT csl_work_id AS WorkId, csl_boundary_id AS BoundaryId
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id WHERE csd_round = ?", [$round]);
		Profiling::EndTimer();
		return $result;
	}

	public function SaveDayEntry(string $date, int $order, int $slideId, bool $isFixed, int $round) : void
	{
		Profiling::BeginTimer();
		$fixed = 0;
		if ($isFixed)
			$fixed = 1;
		App::Db()->execute("INSERT INTO content_slide_day (csd_date, csd_order, csd_slide_id, csd_is_fixed, csd_round)
			VALUES (?, ?, ?, ?, ?)
			ON DUPLICATE KEY UPDATE csd_slide_id = VALUES(csd_slide_id), csd_is_fixed = VALUES(csd_is_fixed),
				csd_round = VALUES(csd_round)", [$date, $order, $slideId, $fixed, $round]);
		App::Db()->execute("UPDATE content_slide SET csl_last_shown = ? WHERE csl_id = ?
			AND (csl_last_shown IS NULL OR csl_last_shown < ?)", [$date, $slideId, $date]);
		Profiling::EndTimer();
	}

	public function ClearDay(string $date) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_slide_day WHERE csd_date = ?", [$date]);
		Profiling::EndTimer();
	}

	/** @return array filas de content_variable_text por id de variable */
	public function VariableTexts() : array
	{
		Profiling::BeginTimer();
		$ret = [];
		foreach (App::Db()->fetchAll("SELECT * FROM content_variable_text") as $row)
			$ret[intval($row['cvx_variable_id'])] = $row;
		Profiling::EndTimer();
		return $ret;
	}

	public function SaveVariableText(int $variableId, array $values) : void
	{
		Profiling::BeginTimer();
		$values['cvx_variable_id'] = $variableId;
		$columns = array_keys($values);
		$updates = [];
		foreach ($columns as $column)
			$updates[] = "$column = VALUES($column)";
		App::Db()->execute("INSERT INTO content_variable_text (" . implode(', ', $columns) . ")
			VALUES (" . PlaceModel::Marks($columns) . ") ON DUPLICATE KEY UPDATE " . implode(', ', $updates),
			array_values($values));
		Profiling::EndTimer();
	}
}
