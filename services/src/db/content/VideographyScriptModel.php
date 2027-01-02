<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Videografías compuestas: conservan sus elecciones y se actualizan cuando quedan vencidas. */
class VideographyScriptModel
{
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
				vsc_choices, vsc_hash, vsc_data_date, vsc_data_version, vsc_update)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())
			ON DUPLICATE KEY UPDATE vsc_script = VALUES(vsc_script), vsc_cover = VALUES(vsc_cover), vsc_choices = VALUES(vsc_choices),
				vsc_hash = VALUES(vsc_hash), vsc_data_date = VALUES(vsc_data_date), vsc_data_version = VALUES(vsc_data_version),
				vsc_update = NOW()",
			[$placeId, $topicId, $values['script'], $values['cover'], $values['choices'], $values['hash'], $values['dataDate'],
				$values['dataVersion']]);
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

	/** Sube cada vez que cambian las cifras o los textos con los que se componen. */
	public function CurrentDataVersion() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT ver_value FROM version WHERE ver_name = 'CONTENT_VIDEOGRAPHIES'");
		Profiling::EndTimer();
		return $result;
	}

	public function MarkCurrent(int $id, int $dataVersion) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("UPDATE content_place_videography SET vsc_data_version = ? WHERE vsc_id = ?", [$dataVersion, $id]);
		Profiling::EndTimer();
	}

	/** Las de temas deshabilitados no se cuentan: no se ofrecen ni se actualizan. */
	public function CountExpired() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_videography
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id AND vto_is_enabled = 1
			WHERE vsc_data_version < ?", [$this->CurrentDataVersion()]);
		Profiling::EndTimer();
		return $result;
	}

	public function CountPlaces() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place WHERE cpc_has_page = 1");
		Profiling::EndTimer();
		return $result;
	}

	public function CountPlacesWithoutAny() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place WHERE cpc_has_page = 1
			AND NOT EXISTS (SELECT 1 FROM content_place_videography WHERE vsc_place_id = cpc_id)");
		Profiling::EndTimer();
		return $result;
	}

	/** Un tramo de los lugares con ficha, en orden estable. */
	public function PlacesAfter(int $afterPlaceId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpc_id AS PlaceId, cpc_clipping_region_item_id AS ItemId FROM content_place
			WHERE cpc_has_page = 1 AND cpc_id > ? ORDER BY cpc_id LIMIT " . $limit, [$afterPlaceId]);
		Profiling::EndTimer();
		return $result;
	}

	/** Un tramo de las portadas de las videografías al día, en orden estable. */
	public function CurrentCovers(int $afterId, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vsc_id, vsc_hash, vsc_cover, cpc_clipping_region_item_id AS ItemId
			FROM content_place_videography
			JOIN content_place ON cpc_id = vsc_place_id
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id AND vto_is_enabled = 1
			WHERE vsc_data_version >= ? AND vsc_id > ? ORDER BY vsc_id LIMIT " . $limit, [$this->CurrentDataVersion(), $afterId]);
		Profiling::EndTimer();
		return $result;
	}

	public function CountCurrentCovers() : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_videography
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id AND vto_is_enabled = 1
			WHERE vsc_data_version >= ?", [$this->CurrentDataVersion()]);
		Profiling::EndTimer();
		return $result;
	}

	public function HashOf(int $id) : ?string
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarNullable("SELECT vsc_hash FROM content_place_videography WHERE vsc_id = ?", [$id]);
		Profiling::EndTimer();
		return $result;
	}

	public function StoredTopics(int $placeId) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAllColumn("SELECT vto_key FROM content_place_videography
			JOIN content_videography_topic ON vto_id = vsc_videography_topic_id AND vto_is_enabled = 1
			WHERE vsc_place_id = ?", [$placeId]);
		Profiling::EndTimer();
		return $result;
	}
}
