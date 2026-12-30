<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\services\common\BaseService;
use helena\services\content\calculation\PendingCalculations;
use helena\services\content\ContentInvalidation;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Niveles de lugar, sus excepciones y las ediciones. */
class StudioPlaceLevelService extends BaseService
{
	public function GetPlaceLevels() : array
	{
		Profiling::BeginTimer();
		$levels = App::Db()->fetchAll("SELECT cpl_id AS Id, cpl_boundary_id AS BoundaryId, bou_caption AS BoundaryCaption,
				cpl_caption AS Caption, cpl_caption_plural AS CaptionPlural, cpl_slug AS Slug, cpl_order AS SortOrder,
				cpl_is_country AS IsCountry, cpl_is_grouping AS IsGrouping, cpl_is_enabled AS IsEnabled,
				(SELECT COUNT(*) FROM content_place WHERE cpc_place_level_id = cpl_id AND cpc_has_page = 1) AS Places
			FROM content_place_level LEFT JOIN boundary ON bou_id = cpl_boundary_id
			ORDER BY cpl_order, cpl_id");
		foreach ($levels as &$level)
		{
			$level['ChildLevelIds'] = array_map('intval', App::Db()->fetchAllColumn("SELECT cph_child_place_level_id
				FROM content_place_level_child WHERE cph_place_level_id = ? ORDER BY cph_order, cph_id", [$level['Id']]));
		}
		unset($level);
		$ret = [
			'Levels' => $levels,
			'Exceptions' => $this->GetExceptions(),
			'Boundaries' => App::Db()->fetchAll("SELECT bou_id AS Id, bou_caption AS Caption FROM boundary ORDER BY bou_caption"),
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function GetExceptions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cpx_id AS Id, cpx_place_level_id AS LevelId, cpx_clipping_region_item_id AS ItemId,
				cli_caption AS ItemCaption, cpx_caption AS Caption, cpx_caption_plural AS CaptionPlural, cpx_hide AS IsHidden
			FROM content_place_level_exception
			LEFT JOIN clipping_region_item ON cli_id = cpx_clipping_region_item_id
			ORDER BY cpx_place_level_id, cli_caption");
		Profiling::EndTimer();
		return $result;
	}

	public function SearchRegionItems(string $text) : array
	{
		Profiling::BeginTimer();
		if (mb_strlen(trim($text)) < 2)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = App::Db()->fetchAll("SELECT cli_id AS Id, cli_caption AS Caption, clr_caption AS RegionCaption
			FROM clipping_region_item JOIN clipping_region ON clr_id = cli_clipping_region_id
			WHERE cli_caption LIKE ? ORDER BY clr_caption, cli_caption LIMIT 30", [trim($text) . '%']);
		Profiling::EndTimer();
		return $result;
	}

	public function UpdatePlaceLevel(array $level) : string
	{
		Profiling::BeginTimer();
		$this->CheckLevel($level);
		$id = intval($level['Id']);
		$values = [$this->BoundaryIdOf($level), trim($level['Caption']), trim($level['CaptionPlural']), trim($level['Slug']),
			intval($level['SortOrder']), intval((bool) $level['IsCountry']), intval((bool) $level['IsGrouping']),
			intval((bool) $level['IsEnabled'])];
		if ($id === 0)
		{
			App::Db()->execute("INSERT INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug,
					cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) VALUES (?, ?, ?, ?, ?, ?, ?, ?)", $values);
			$id = App::Db()->lastInsertId();
			PendingCalculations::MarkPlaces();
		}
		else
		{
			if ($this->ChangesPlaces($id, $level))
				PendingCalculations::MarkPlaces();
			App::Db()->execute("UPDATE content_place_level SET cpl_boundary_id = ?, cpl_caption = ?, cpl_caption_plural = ?,
					cpl_slug = ?, cpl_order = ?, cpl_is_country = ?, cpl_is_grouping = ?, cpl_is_enabled = ? WHERE cpl_id = ?",
				array_merge($values, [$id]));
		}
		$this->SaveChildren($id, $level['ChildLevelIds']);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	/** El país no toma una delimitación: es el recorte raíz. */
	private function BoundaryIdOf(array $level) : ?int
	{
		if ((bool) $level['IsCountry'])
			return null;
		return intval($level['BoundaryId']);
	}

	private function CheckLevel(array $level) : void
	{
		Profiling::BeginTimer();
		if ($this->BoundaryIdOf($level) === 0)
			throw new PublicException('Elija la delimitación cuyos ítems son los lugares del nivel.');
		if (trim($level['Caption']) === '' || trim($level['CaptionPlural']) === '')
			throw new PublicException('Indique el nombre en singular y en plural.');
		if (preg_match('/^[a-z0-9-]+$/', trim($level['Slug'])) !== 1)
			throw new PublicException('La parte de la dirección solo admite letras minúsculas sin acentos, números y guiones.');
		$repeated = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_level
			WHERE (cpl_slug = ? OR cpl_boundary_id = ? OR (cpl_is_country = 1 AND ?)) AND cpl_id <> ?",
			[trim($level['Slug']), $this->BoundaryIdOf($level), intval((bool) $level['IsCountry']), intval($level['Id'])]);
		if ($repeated > 0)
			throw new PublicException('Ya hay un nivel con esa delimitación o con esa dirección.');
		Profiling::EndTimer();
	}

	private function ChangesPlaces(int $id, array $level) : bool
	{
		Profiling::BeginTimer();
		$stored = App::Db()->fetchAssoc("SELECT cpl_boundary_id, cpl_is_country, cpl_is_grouping, cpl_is_enabled
			FROM content_place_level WHERE cpl_id = ?", [$id]);
		$result = intval($stored['cpl_boundary_id']) !== intval($this->BoundaryIdOf($level))
			|| intval($stored['cpl_is_country']) !== intval((bool) $level['IsCountry'])
			|| intval($stored['cpl_is_grouping']) !== intval((bool) $level['IsGrouping'])
			|| intval($stored['cpl_is_enabled']) !== intval((bool) $level['IsEnabled']);
		Profiling::EndTimer();
		return $result;
	}

	private function SaveChildren(int $levelId, array $childIds) : void
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_place_level_child WHERE cph_place_level_id = ?", [$levelId]);
		foreach (array_values($childIds) as $order => $childId)
		{
			App::Db()->execute("INSERT INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order)
				VALUES (?, ?, ?)", [$levelId, intval($childId), $order]);
		}
		Profiling::EndTimer();
	}

	public function UpdateException(array $exception) : string
	{
		Profiling::BeginTimer();
		if (intval($exception['ItemId']) === 0)
			throw new PublicException('Elija el lugar al que se aplica la excepción.');
		$values = [intval($exception['LevelId']), intval($exception['ItemId']), $this->TextOrNull($exception['Caption']),
			$this->TextOrNull($exception['CaptionPlural']), intval((bool) $exception['IsHidden'])];
		if (intval($exception['Id']) === 0)
		{
			App::Db()->execute("INSERT INTO content_place_level_exception (cpx_place_level_id, cpx_clipping_region_item_id,
					cpx_caption, cpx_caption_plural, cpx_hide) VALUES (?, ?, ?, ?, ?)", $values);
		}
		else
		{
			App::Db()->execute("UPDATE content_place_level_exception SET cpx_place_level_id = ?, cpx_clipping_region_item_id = ?,
					cpx_caption = ?, cpx_caption_plural = ?, cpx_hide = ? WHERE cpx_id = ?",
				array_merge($values, [intval($exception['Id'])]));
		}
		PendingCalculations::MarkPlaces();
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function DeleteException(int $exceptionId) : string
	{
		Profiling::BeginTimer();
		App::Db()->execute("DELETE FROM content_place_level_exception WHERE cpx_id = ?", [$exceptionId]);
		PendingCalculations::MarkPlaces();
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	private function TextOrNull(?string $text) : ?string
	{
		if ($text === null || trim($text) === '')
			return null;
		return trim($text);
	}

	public function GetEditions() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT ced_id AS Id, ced_edition AS Edition, ced_caption AS Caption, ced_note AS Note,
				ced_date AS Date FROM content_edition ORDER BY ced_date");
		Profiling::EndTimer();
		return $result;
	}

	public function UpdateEdition(array $edition) : string
	{
		Profiling::BeginTimer();
		if (trim($edition['Edition']) === '' || trim($edition['Caption']) === '')
			throw new PublicException('Indique el año o rótulo y el nombre de la edición.');
		if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $edition['Date']) !== 1)
			throw new PublicException('La fecha va en el formato AAAA-MM-DD.');
		$values = [trim($edition['Edition']), trim($edition['Caption']), $this->TextOrNull($edition['Note']), $edition['Date']];
		if (intval($edition['Id']) === 0)
			App::Db()->execute("INSERT INTO content_edition (ced_edition, ced_caption, ced_note, ced_date) VALUES (?, ?, ?, ?)", $values);
		else
		{
			App::Db()->execute("UPDATE content_edition SET ced_edition = ?, ced_caption = ?, ced_note = ?, ced_date = ?
				WHERE ced_id = ?", array_merge($values, [intval($edition['Id'])]));
		}
		ContentHistory::MarkContentChanged();
		ContentInvalidation::ExpireVideographies();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function DeleteEdition(int $editionId) : string
	{
		Profiling::BeginTimer();
		$used = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_place_value WHERE cpv_edition_id = ?", [$editionId]);
		if ($used > 0)
			throw new PublicException('La edición tiene valores calculados: no se puede eliminar.');
		App::Db()->execute("DELETE FROM content_edition WHERE ced_id = ?", [$editionId]);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}
}
