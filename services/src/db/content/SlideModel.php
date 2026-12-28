<?php

namespace helena\db\content;

use helena\classes\App;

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
		$row = App::Db()->fetchAssoc("SELECT * FROM content_slide WHERE csl_id = ?", [$slideId]);
		if (!$row)
			return null;
		return $row;
	}

	public function IsShowable(int $slideId) : bool
	{
		return App::Db()->fetchScalar("SELECT COUNT(*) FROM content_slide WHERE csl_id = ? AND " . self::SHOWABLE, [$slideId]) > 0;
	}

	public function OfWork(int $workId) : array
	{
		return App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_work_id = ? ORDER BY csl_id", [$workId]);
	}

	public function OfMetric(int $metricId) : array
	{
		return App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_metric_id = ?", [$metricId]);
	}

	public function OfBoundary(int $boundaryId) : array
	{
		return App::Db()->fetchAll("SELECT * FROM content_slide WHERE csl_boundary_id = ? ORDER BY csl_id", [$boundaryId]);
	}

	public function Insert(array $values) : int
	{
		$values['csl_update'] = date('Y-m-d H:i:s');
		$columns = array_keys($values);
		App::Db()->execute("INSERT INTO content_slide (" . implode(', ', $columns) . ")
			VALUES (" . PlaceModel::Marks($columns) . ")", array_values($values));
		return intval(App::Db()->lastInsertId());
	}

	public function Update(int $slideId, array $values) : void
	{
		$values['csl_update'] = date('Y-m-d H:i:s');
		$assignments = [];
		foreach (array_keys($values) as $column)
			$assignments[] = $column . ' = ?';
		$params = array_values($values);
		$params[] = $slideId;
		App::Db()->execute("UPDATE content_slide SET " . implode(', ', $assignments) . " WHERE csl_id = ?", $params);
	}

	public function Delete(int $slideId) : void
	{
		App::Db()->execute("DELETE FROM content_slide WHERE csl_id = ?", [$slideId]);
	}

	public function ApprovedQuestions() : array
	{
		return App::Db()->fetchAll("SELECT csl_id, csl_recipe FROM content_slide WHERE csl_type = 'question' AND "
			. self::SHOWABLE . " ORDER BY csl_id");
	}

	/** Propuestas y aprobadas, para revisar en studio. */
	public function ForReview(string $status) : array
	{
		return App::Db()->fetchAll("SELECT content_slide.*, met_title AS WorkCaption, bou_caption AS BoundaryCaption
			FROM content_slide
			LEFT JOIN work ON wrk_id = csl_work_id
			LEFT JOIN metadata ON met_id = wrk_metadata_id
			LEFT JOIN boundary ON bou_id = csl_boundary_id
			WHERE csl_status = ? ORDER BY csl_update DESC, csl_work_id, csl_id LIMIT 500", [$status]);
	}

	public function CountByStatus(string $status) : int
	{
		return intval(App::Db()->fetchScalar("SELECT COUNT(*) FROM content_slide WHERE csl_status = ?", [$status]));
	}

	/** Las láminas que pueden entrar en el sorteo, con lo que decide el turno. */
	public function Candidates(string $month) : array
	{
		return App::Db()->fetchAll("SELECT csl_id AS Id, csl_type AS Type, csl_work_id AS WorkId, csl_boundary_id AS BoundaryId,
				csl_last_shown AS LastShown,
				(SELECT sta_hits FROM statistic WHERE sta_type = 'M' AND sta_element_id = csl_metric_id AND sta_month = ? LIMIT 1) AS Hits,
				(SELECT mtr_metric_group_id FROM metric WHERE mtr_id = IFNULL(csl_metric_id,
					(SELECT MIN(mvr_metric_id) FROM metric_version WHERE mvr_work_id = csl_work_id))) AS TopicId
			FROM content_slide WHERE " . self::SHOWABLE, [$month]);
	}

	/** Las láminas de un día que siguen pudiendo mostrarse, en orden. */
	public function Day(string $date) : array
	{
		return App::Db()->fetchAll("SELECT content_slide.*, csd_order AS DayOrder, csd_is_fixed AS IsFixed
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id
			WHERE csd_date = ? AND " . self::SHOWABLE . " ORDER BY csd_order", [$date]);
	}

	/** Todo lo guardado de un día, se pueda mostrar o no. */
	public function DayEntries(string $date) : array
	{
		return App::Db()->fetchAll("SELECT csd_order AS DayOrder, csd_slide_id AS SlideId, csd_is_fixed AS IsFixed,
				csl_work_id AS WorkId, csl_boundary_id AS BoundaryId
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id
			WHERE csd_date = ? ORDER BY csd_order", [$date]);
	}

	public function CurrentRound() : int
	{
		return intval(App::Db()->fetchScalar("SELECT IFNULL(MAX(csd_round), 1) FROM content_slide_day"));
	}

	/** Cartografías y delimitaciones que ya salieron en la vuelta. */
	public function ShownInRound(int $round) : array
	{
		return App::Db()->fetchAll("SELECT DISTINCT csl_work_id AS WorkId, csl_boundary_id AS BoundaryId
			FROM content_slide_day JOIN content_slide ON csl_id = csd_slide_id WHERE csd_round = ?", [$round]);
	}

	public function SaveDayEntry(string $date, int $order, int $slideId, bool $isFixed, int $round) : void
	{
		$fixed = 0;
		if ($isFixed)
			$fixed = 1;
		App::Db()->execute("INSERT INTO content_slide_day (csd_date, csd_order, csd_slide_id, csd_is_fixed, csd_round)
			VALUES (?, ?, ?, ?, ?)
			ON DUPLICATE KEY UPDATE csd_slide_id = VALUES(csd_slide_id), csd_is_fixed = VALUES(csd_is_fixed),
				csd_round = VALUES(csd_round)", [$date, $order, $slideId, $fixed, $round]);
		App::Db()->execute("UPDATE content_slide SET csl_last_shown = ? WHERE csl_id = ?
			AND (csl_last_shown IS NULL OR csl_last_shown < ?)", [$date, $slideId, $date]);
	}

	public function ClearDay(string $date) : void
	{
		App::Db()->execute("DELETE FROM content_slide_day WHERE csd_date = ?", [$date]);
	}

	/** @return array filas de content_variable_text por id de variable */
	public function VariableTexts() : array
	{
		$ret = [];
		foreach (App::Db()->fetchAll("SELECT * FROM content_variable_text") as $row)
			$ret[intval($row['cvx_variable_id'])] = $row;
		return $ret;
	}

	public function SaveVariableText(int $variableId, array $values) : void
	{
		$values['cvx_variable_id'] = $variableId;
		$columns = array_keys($values);
		$updates = [];
		foreach ($columns as $column)
			$updates[] = "$column = VALUES($column)";
		App::Db()->execute("INSERT INTO content_variable_text (" . implode(', ', $columns) . ")
			VALUES (" . PlaceModel::Marks($columns) . ") ON DUPLICATE KEY UPDATE " . implode(', ', $updates),
			array_values($values));
	}
}
