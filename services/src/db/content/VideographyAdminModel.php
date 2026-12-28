<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Lecturas y cambios que hace studio sobre las definiciones de las videografías. */
class VideographyAdminModel
{
	public function Texts() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vtx_id AS Id, vtx_purpose AS Purpose, vtx_case AS `Case`, vtx_text AS Text,
				vtx_status AS Status, vst_key AS Strategy, vca_key AS Card, vte_caption AS Template
			FROM content_videography_text
			LEFT JOIN content_videography_strategy ON vst_id = vtx_videography_strategy_id
			LEFT JOIN content_videography_strategy_card ON vca_id = vtx_videography_strategy_card_id
			LEFT JOIN content_videography_topic_template ON vte_id = vtx_videography_topic_template_id
			ORDER BY vst_key, vca_key, vte_caption, vtx_purpose, vtx_case, vtx_order, vtx_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Text(int $id) : ?array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc("SELECT * FROM content_videography_text WHERE vtx_id = ?", [$id]);
		if (!$row)
		{
			Profiling::EndTimer();
			return null;
		}
		Profiling::EndTimer();
		return $row;
	}

	public function UpdateText(int $id, string $text) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("UPDATE content_videography_text SET vtx_text = ? WHERE vtx_id = ?", [$text, $id]);
		Profiling::EndTimer();
	}

	public function SetTextStatus(array $ids, string $status) : void
	{
		Profiling::BeginTimer();
		if (count($ids) === 0)
		{
			Profiling::EndTimer();
			return;
		}
		App::Db()->execute("UPDATE content_videography_text SET vtx_status = ? WHERE vtx_id IN (" . PlaceModel::Marks($ids) . ")",
			array_merge([$status], $ids));
		Profiling::EndTimer();
	}

	/** Cantidad de textos aprobados con el mismo destino, para no dejar un caso sin ninguno. */
	public function ApprovedSiblings(array $text) : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_videography_text
			WHERE vtx_status = 'A' AND vtx_id <> ? AND vtx_purpose = ? AND vtx_case <=> ?
				AND vtx_videography_strategy_id <=> ? AND vtx_videography_strategy_card_id <=> ?
				AND vtx_videography_topic_template_id <=> ?",
			[$text['vtx_id'], $text['vtx_purpose'], $text['vtx_case'], $text['vtx_videography_strategy_id'],
				$text['vtx_videography_strategy_card_id'], $text['vtx_videography_topic_template_id']]);
		Profiling::EndTimer();
		return $result;
	}

	public function InsertProposal(array $source, string $text) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("INSERT INTO content_videography_text (vtx_videography_strategy_id, vtx_videography_strategy_card_id,
				vtx_videography_topic_template_id, vtx_purpose, vtx_case, vtx_text, vtx_order, vtx_status)
			VALUES (?, ?, ?, ?, ?, ?, ?, 'P')",
			[$source['vtx_videography_strategy_id'], $source['vtx_videography_strategy_card_id'],
				$source['vtx_videography_topic_template_id'], $source['vtx_purpose'], $source['vtx_case'], $text,
				intval($source['vtx_order']) + 1]);
		Profiling::EndTimer();
	}

	public function Indicators() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vin_id AS Id, vin_key AS `Key`, vin_caption AS Caption, vin_short_caption AS ShortCaption,
				vin_unit AS Unit, vin_minimum_change AS MinimumChange, vin_highlight AS Highlight, vin_is_sensitive AS IsSensitive,
				vin_voice_unit AS VoiceUnit, vin_voice_singular AS VoiceSingular, vin_voice_plural AS VoicePlural,
				vin_voice_subject AS VoiceSubject, vin_measure_category_id IS NOT NULL AS HasSource, vto_caption AS Topic
			FROM content_videography_indicator
			LEFT JOIN content_videography_topic ON vto_id = vin_videography_topic_id ORDER BY vto_order, vin_id");
		Profiling::EndTimer();
		return $result;
	}

	public function UpdateRow(string $table, string $idColumn, int $id, array $values) : void
	{
		Profiling::BeginTimer();
		$assignments = [];
		foreach (array_keys($values) as $column)
			$assignments[] = $column . " = ?";
		App::Db()->execute("UPDATE " . $table . " SET " . implode(', ', $assignments) . " WHERE " . $idColumn . " = ?",
			array_merge(array_values($values), [$id]));
		Profiling::EndTimer();
	}

	public function Levels() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vpl_id AS Id, vpl_key AS `Key`, cpl_caption_plural AS Level, cli_caption AS Exception,
				vpl_label AS Label, vpl_gender AS Gender, vpl_voice_place AS VoicePlace, vpl_voice_of_place AS VoiceOfPlace,
				vpl_voice_in_place AS VoiceInPlace, vpl_voice_peers AS VoicePeers, vpl_title_format AS TitleFormat
			FROM content_place_level_videography
			JOIN content_place_level ON cpl_id = vpl_place_level_id
			LEFT JOIN clipping_region_item ON cli_id = vpl_exception_clipping_region_item_id
			ORDER BY cpl_order, vpl_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Templates() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vte_id AS Id, vte_key AS `Key`, vte_caption AS Caption, vte_is_enabled AS IsEnabled,
				vto_key AS TopicKey, vto_caption AS Topic
			FROM content_videography_topic_template
			JOIN content_videography_topic ON vto_id = vte_videography_topic_id ORDER BY vto_order, vte_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Styles() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vsl_id AS Id, vsl_kind AS Kind, vsl_key AS `Key`, vsl_is_enabled AS IsEnabled
			FROM content_videography_style ORDER BY vsl_kind, vsl_id");
		Profiling::EndTimer();
		return $result;
	}

	public function EnabledStylesOfSameKind(int $id) : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_videography_style WHERE vsl_is_enabled = 1 AND vsl_id <> ?
			AND vsl_kind = (SELECT vsl_kind FROM content_videography_style WHERE vsl_id = ?)", [$id, $id]);
		Profiling::EndTimer();
		return $result;
	}

	/** Lugares con ficha de un nivel, para elegir sobre cuál ver una plantilla. */
	public function PlacesByCaption(string $text, int $limit) : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpc_clipping_region_item_id AS Id, cpc_caption AS Caption, cpl_caption AS Level
			FROM content_place JOIN content_place_level ON cpl_id = cpc_place_level_id
			WHERE cpc_caption LIKE ? AND cpl_is_country = 0 ORDER BY cpl_order, cpc_population DESC LIMIT " . $limit,
			['%' . addcslashes($text, '%_\\') . '%']);
		Profiling::EndTimer();
		return $result;
	}
}
