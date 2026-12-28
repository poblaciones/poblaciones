<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Videografías compuestas: mientras exista el registro, el lugar muestra siempre la misma. */
class VideographyScriptModel
{
	private const CALCULATION_KIND = 'videographies';

	public function Find(int $placeId, int $topicId) : ?array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc("SELECT * FROM content_place_videography
			WHERE vsc_place_id = ? AND vsc_videography_topic_id = ?", [$placeId, $topicId]);
		if (!$row)
		{
			Profiling::EndTimer();
			return null;
		}
		Profiling::EndTimer();
		return $row;
	}

	public function TopicId(string $key) : ?int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarIntNullable("SELECT vto_id FROM content_videography_topic
			WHERE vto_key = ? AND vto_is_enabled = 1", [$key]);
		Profiling::EndTimer();
		return $result;
	}

	public function Save(int $placeId, int $topicId, array $values) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("INSERT INTO content_place_videography (vsc_place_id, vsc_videography_topic_id, vsc_script, vsc_cover,
				vsc_choices, vsc_hash, vsc_data_date, vsc_update)
			VALUES (?, ?, ?, ?, ?, ?, ?, NOW())
			ON DUPLICATE KEY UPDATE vsc_script = VALUES(vsc_script), vsc_cover = VALUES(vsc_cover), vsc_choices = VALUES(vsc_choices),
				vsc_hash = VALUES(vsc_hash), vsc_data_date = VALUES(vsc_data_date), vsc_update = NOW()",
			[$placeId, $topicId, $values['script'], $values['cover'], $values['choices'], $values['hash'], $values['dataDate']]);
		Profiling::EndTimer();
	}

	public function Count() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_videography");
		Profiling::EndTimer();
		return $result;
	}

	/** Un tramo de las guardadas, en orden estable, con lo necesario para recomponerlas. */
	public function Stored(int $afterId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vsc_id, vsc_place_id, vsc_videography_topic_id, vsc_script, vsc_choices, vsc_hash,
				vto_key, cpc_clipping_region_item_id
			FROM content_place_videography
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id
			JOIN content_place ON cpc_id = vsc_place_id
			WHERE vsc_id > ? ORDER BY vsc_id LIMIT " . $limit, [$afterId]);
		Profiling::EndTimer();
		return $result;
	}

	public function Delete(int $id) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_place_videography WHERE vsc_id = ?", [$id]);
		Profiling::EndTimer();
	}

	public function DataDate() : string
	{
		Profiling::BeginTimer();
		$date = App::Db()->fetchScalarNullable("SELECT DATE(MAX(cca_update)) FROM content_calculation WHERE cca_kind = 'values'");
		if ($date === null)
		{
			$result = date('Y-m-d');
			Profiling::EndTimer();
			return $result;
		}
		Profiling::EndTimer();
		return $date;
	}

	/** Marca que hay un recálculo que espera la confirmación de un administrador. */
	public function SetPendingReview(?string $report) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_calculation WHERE cca_kind = ?", [self::CALCULATION_KIND]);
		if ($report !== null)
		{
			App::Db()->execute("INSERT INTO content_calculation (cca_kind, cca_status, cca_error, cca_update) VALUES (?, 'P', ?, NOW())",
				[self::CALCULATION_KIND, $report]);
		}
		Profiling::EndTimer();
	}

	public function PendingReview() : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT cca_error FROM content_calculation WHERE cca_kind = ?", [self::CALCULATION_KIND]);
		Profiling::EndTimer();
		return $result;
	}
}
