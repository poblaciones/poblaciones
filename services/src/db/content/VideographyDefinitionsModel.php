<?php

namespace helena\db\content;

use helena\classes\App;
use minga\framework\Profiling;

/** Tablas con las definiciones de las videografías. El orden por id importa: los sorteos dependen de él. */
class VideographyDefinitionsModel
{
	public function Insert(string $table, array $values) : int
	{
		Profiling::BeginTimer();
		$columns = array_keys($values);
		App::Db()->execute("INSERT INTO " . $table . " (" . implode(', ', $columns) . ")
			VALUES (" . PlaceModel::Marks($columns) . ")", array_values($values));
		$result = intval(App::Db()->lastInsertId());
		Profiling::EndTimer();
		return $result;
	}

	public function HasDefinitions() : bool
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_videography_topic") > 0;
		Profiling::EndTimer();
		return $result;
	}

	public function MetricGroupId(?string $slug) : ?int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarIntNullable("SELECT lgr_id FROM metric_group WHERE lgr_slug = ?", [$slug]);
		Profiling::EndTimer();
		return $result;
	}

	public function PlaceLevel(string $slug) : ?array
	{
		Profiling::BeginTimer();
		$level = App::Db()->fetchAssoc("SELECT cpl_id, cpl_boundary_id FROM content_place_level WHERE cpl_slug = ?", [$slug]);
		if (!$level)
		{
			Profiling::EndTimer();
			return null;
		}
		Profiling::EndTimer();
		return $level;
	}

	public function ItemByCode(array $regionIds, string $code) : ?int
	{
		Profiling::BeginTimer();
		if (count($regionIds) === 0)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = App::Db()->fetchScalarIntNullable("SELECT cli_id FROM clipping_region_item
			WHERE cli_clipping_region_id IN (" . PlaceModel::Marks($regionIds) . ") AND cli_code = ? LIMIT 1",
			array_merge($regionIds, [$code]));
		Profiling::EndTimer();
		return $result;
	}

	public function CategoryId(string $measureKey, string $categoryCaption) : ?int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarIntNullable("SELECT cmc_id FROM content_measure_category
			JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = ? AND cmc_caption = ?", [$measureKey, $categoryCaption]);
		Profiling::EndTimer();
		return $result;
	}

	/** «dueno»: columna y id de la estrategia, ficha o plantilla; vacío en los cierres generales. */
	public function HasText(array $owner, string $purpose, string $case, string $text) : bool
	{
		Profiling::BeginTimer();
		$condition = "vtx_videography_strategy_id IS NULL AND vtx_videography_strategy_card_id IS NULL
			AND vtx_videography_topic_template_id IS NULL";
		$params = [$purpose, $case, $text];
		foreach ($owner as $column => $id)
		{
			$condition = $column . " = ?";
			$params[] = $id;
		}
		$result = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_videography_text
			WHERE vtx_purpose = ? AND IFNULL(vtx_case, '') = ? AND vtx_text = ? AND " . $condition, $params) > 0;
		Profiling::EndTimer();
		return $result;
	}

	public function IdsByKey(string $table, string $keyColumn, string $idColumn) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT " . $keyColumn . " AS `Key`, " . $idColumn . " AS Id FROM " . $table);
		$result = array_column($rows, 'Id', 'Key');
		Profiling::EndTimer();
		return $result;
	}

	public function Topics() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vto_id, vto_key, vto_caption, vto_icon, vto_is_presentation, lgr_slug
			FROM content_videography_topic
			LEFT JOIN metric_group ON lgr_id = vto_metric_group_id
			WHERE vto_is_enabled = 1 ORDER BY vto_order, vto_id");
		Profiling::EndTimer();
		return $result;
	}

	public function PlaceLevels() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vpl.*, level.cpl_slug, level.cpl_caption_plural, level.cpl_id AS level_id,
				exception_item.cli_code AS exception_code, peers.cpl_slug AS peers_slug, parts.cpl_slug AS parts_slug
			FROM content_place_level_videography AS vpl
			JOIN content_place_level AS level ON level.cpl_id = vpl.vpl_place_level_id
			LEFT JOIN content_place_level AS peers ON peers.cpl_id = vpl.vpl_peers_place_level_id
			LEFT JOIN content_place_level AS parts ON parts.cpl_id = vpl.vpl_parts_place_level_id
			LEFT JOIN clipping_region_item AS exception_item ON exception_item.cli_id = vpl.vpl_exception_clipping_region_item_id
			ORDER BY vpl_exception_clipping_region_item_id IS NOT NULL, level.cpl_order, vpl.vpl_id");
		Profiling::EndTimer();
		return $result;
	}

	public function PlaceLevelTopics() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vpt_place_level_videography_id, vto_key
			FROM content_place_level_videography_topic
			JOIN content_videography_topic ON vto_id = vpt_videography_topic_id
			WHERE vto_is_enabled = 1 ORDER BY vpt_place_level_videography_id, vpt_order");
		Profiling::EndTimer();
		return $result;
	}

	public function Indicators() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vin.*, vto_key FROM content_videography_indicator AS vin
			LEFT JOIN content_videography_topic ON vto_id = vin_videography_topic_id ORDER BY vin_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Strategies() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_videography_strategy ORDER BY vst_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Cards() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vca.*, vst_key, vin_key FROM content_videography_strategy_card AS vca
			JOIN content_videography_strategy ON vst_id = vca_videography_strategy_id
			LEFT JOIN content_videography_indicator ON vin_id = vca_videography_indicator_id ORDER BY vca_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Templates() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vte.*, vto_key FROM content_videography_topic_template AS vte
			JOIN content_videography_topic ON vto_id = vte_videography_topic_id
			WHERE vte_is_enabled = 1 ORDER BY vte_id");
		Profiling::EndTimer();
		return $result;
	}

	public function TemplateSteps() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vts_videography_topic_template_id, vts_cards
			FROM content_videography_topic_template_step ORDER BY vts_videography_topic_template_id, vts_order");
		Profiling::EndTimer();
		return $result;
	}

	/** Solo los textos aprobados entran en las videografías. */
	public function ApprovedTexts() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_videography_text WHERE vtx_status = 'A' ORDER BY vtx_order, vtx_id");
		Profiling::EndTimer();
		return $result;
	}

	public function Resources() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT * FROM content_videography_resource ORDER BY vre_id");
		Profiling::EndTimer();
		return $result;
	}

	public function EnabledStyles() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT vsl_kind, vsl_key, vsl_file, vsl_credit FROM content_videography_style
			WHERE vsl_is_enabled = 1 ORDER BY vsl_id");
		Profiling::EndTimer();
		return $result;
	}
}
