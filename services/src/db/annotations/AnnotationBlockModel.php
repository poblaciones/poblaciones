<?php

namespace helena\db\annotations;

use helena\classes\App;
use minga\framework\Profiling;

// Bloques de los comentarios: el contenido de un comentario es una sucesión de bloques, el primero escrito al crearlo.
class AnnotationBlockModel
{
	private function SelectSql(): string
	{
		return "SELECT aib_id AS Id, aib_item_id AS ItemId, aib_text AS Text, aib_author_id AS AuthorId,
					COALESCE(NULLIF(TRIM(CONCAT(COALESCE(usr_firstname, ''), ' ', COALESCE(usr_lastname, ''))), ''), usr_email) AS AuthorName,
					usr_email AS AuthorEmail, aib_created AS Created, aib_updated AS Updated
				FROM annotation_item_block LEFT JOIN user ON usr_id = aib_author_id";
	}

	public function BlocksOfList(int $listId): array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE aib_item_id IN (SELECT ani_id FROM annotation_item WHERE ani_list_id = ?)
			ORDER BY aib_id", [$listId]);
		Profiling::EndTimer();
		return $rows;
	}

	public function BlocksOfItem(int $itemId): array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE aib_item_id = ? ORDER BY aib_id", [$itemId]);
		Profiling::EndTimer();
		return $rows;
	}

	public function Find(int $blockId): ?array
	{
		return App::Db()->fetchAssoc($this->SelectSql() . " WHERE aib_id = ?", [$blockId]);
	}

	public function Count(int $itemId): int
	{
		return intval(App::Db()->fetchScalar("SELECT COUNT(*) FROM annotation_item_block WHERE aib_item_id = ?", [$itemId]));
	}

	public function Insert(int $itemId, string $text, int $authorId): int
	{
		Profiling::BeginTimer();
		App::Db()->exec("INSERT INTO annotation_item_block (aib_item_id, aib_text, aib_author_id, aib_created, aib_updated)
			VALUES (?, ?, ?, NOW(), NOW())", [$itemId, $text, $authorId]);
		$id = App::Db()->lastInsertId();
		Profiling::EndTimer();
		return $id;
	}

	public function UpdateText(int $blockId, string $text): void
	{
		App::Db()->exec("UPDATE annotation_item_block SET aib_text = ?, aib_updated = NOW() WHERE aib_id = ?", [$text, $blockId]);
	}

	public function Delete(int $blockId): void
	{
		App::Db()->exec("DELETE FROM annotation_item_block WHERE aib_id = ?", [$blockId]);
	}
}
