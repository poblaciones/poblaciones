<?php

namespace helena\db\content;

use helena\classes\App;

/** Nombres de lo que el registro de uso identifica solo por id. */
class UsageNamesModel
{
	public function Place(int $itemId) : string
	{
		return $this->Name("SELECT cpc_caption FROM content_place WHERE cpc_clipping_region_item_id = ?", $itemId);
	}

	public function Slide(int $slideId) : string
	{
		return $this->Name("SELECT COALESCE(csl_custom_text, csl_text) FROM content_slide WHERE csl_id = ?", $slideId);
	}

	private function Name(string $sql, int $id) : string
	{
		$row = App::Db()->fetchAll($sql, [$id]);
		if (count($row) === 0)
			return '(' . $id . ', ya no existe)';
		return (string) reset($row[0]);
	}
}
