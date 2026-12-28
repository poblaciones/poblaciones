<?php

namespace helena\db\content;

use helena\classes\App;

/** Videografías compuestas: mientras exista el registro, el lugar muestra siempre la misma. */
class VideographyScriptModel
{
	private const CALCULATION_KIND = 'videographies';

	public function Find(int $placeId, int $topicId) : ?array
	{
		$row = App::Db()->fetchAssoc("SELECT * FROM content_place_videography
			WHERE vsc_place_id = ? AND vsc_videography_topic_id = ?", [$placeId, $topicId]);
		if (!$row)
			return null;
		return $row;
	}

	public function TopicId(string $key) : ?int
	{
		return App::Db()->fetchScalarIntNullable("SELECT vto_id FROM content_videography_topic
			WHERE vto_key = ? AND vto_is_enabled = 1", [$key]);
	}

	public function Save(int $placeId, int $topicId, array $values) : void
	{
		App::Db()->execute("INSERT INTO content_place_videography (vsc_place_id, vsc_videography_topic_id, vsc_script, vsc_cover,
				vsc_choices, vsc_hash, vsc_data_date, vsc_update)
			VALUES (?, ?, ?, ?, ?, ?, ?, NOW())
			ON DUPLICATE KEY UPDATE vsc_script = VALUES(vsc_script), vsc_cover = VALUES(vsc_cover), vsc_choices = VALUES(vsc_choices),
				vsc_hash = VALUES(vsc_hash), vsc_data_date = VALUES(vsc_data_date), vsc_update = NOW()",
			[$placeId, $topicId, $values['script'], $values['cover'], $values['choices'], $values['hash'], $values['dataDate']]);
	}

	public function Count() : int
	{
		return App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_videography");
	}

	/** Un tramo de las guardadas, en orden estable, con lo necesario para recomponerlas. */
	public function Stored(int $afterId, int $limit) : array
	{
		return App::Db()->fetchAll("SELECT vsc_id, vsc_place_id, vsc_videography_topic_id, vsc_script, vsc_choices, vsc_hash,
				vto_key, cpc_clipping_region_item_id
			FROM content_place_videography
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id
			JOIN content_place ON cpc_id = vsc_place_id
			WHERE vsc_id > ? ORDER BY vsc_id LIMIT " . $limit, [$afterId]);
	}

	public function Delete(int $id) : void
	{
		App::Db()->execute("DELETE FROM content_place_videography WHERE vsc_id = ?", [$id]);
	}

	public function DataDate() : string
	{
		$date = App::Db()->fetchScalarNullable("SELECT DATE(MAX(cca_update)) FROM content_calculation WHERE cca_kind = 'values'");
		if ($date === null)
			return date('Y-m-d');
		return $date;
	}

	/** Marca que hay un recálculo que espera la confirmación de un administrador. */
	public function SetPendingReview(?string $report) : void
	{
		App::Db()->execute("DELETE FROM content_calculation WHERE cca_kind = ?", [self::CALCULATION_KIND]);
		if ($report !== null)
		{
			App::Db()->execute("INSERT INTO content_calculation (cca_kind, cca_status, cca_error, cca_update) VALUES (?, 'P', ?, NOW())",
				[self::CALCULATION_KIND, $report]);
		}
	}

	public function PendingReview() : ?string
	{
		return App::Db()->fetchScalarNullable("SELECT cca_error FROM content_calculation WHERE cca_kind = ?", [self::CALCULATION_KIND]);
	}
}
