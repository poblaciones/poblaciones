<?php

namespace helena\db\annotations;

use helena\classes\App;
use helena\classes\annotations\AnnotationItemData;
use minga\framework\Profiling;

class AnnotationItemModel
{
	private function SelectSql(): string
	{
		return "SELECT ani_id AS Id, ani_list_id AS ListId, ani_type AS Type, ani_caption AS Caption,
					ani_description AS Description, ani_color AS Color, ani_url AS Url, " . ItemGeometrySql::SelectColumns('ani') . ",
					ani_created AS Created, ani_updated AS Updated,
					COALESCE(NULLIF(TRIM(CONCAT(COALESCE(usr_firstname, ''), ' ', COALESCE(usr_lastname, ''))), ''), usr_email) AS AuthorName,
					usr_email AS AuthorEmail
				FROM annotation_item LEFT JOIN user ON usr_id = ani_author_id";
	}

	public function ItemsOfList(int $listId): array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll($this->SelectSql() . " WHERE ani_list_id = ? ORDER BY ani_id", [$listId]);
		$items = [];
		foreach ($rows as $row)
		{
			$items[] = ItemGeometrySql::Decode($row);
		}
		Profiling::EndTimer();
		return $items;
	}

	public function Find(int $itemId): ?array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc($this->SelectSql() . " WHERE ani_id = ?", [$itemId]);
		if ($row !== null)
			$row = ItemGeometrySql::Decode($row);
		Profiling::EndTimer();
		return $row;
	}

	public function Insert(int $listId, AnnotationItemData $item, int $authorId): int
	{
		Profiling::BeginTimer();
		$sql = "INSERT INTO annotation_item (ani_list_id, ani_type, ani_caption, ani_description, ani_color, ani_url, ani_author_id,
					ani_created, ani_updated, ani_geometry, ani_centroid, ani_length_m, ani_area_m2)
				VALUES (?, ?, ?, ?, ?, ?, ?, NOW(), NOW(), " . ItemGeometrySql::InsertValues($item->Geometry) . ")";
		$params = [$listId, $item->Type, $item->Caption, $item->Description, $item->Color, $item->Url, $authorId];
		App::Db()->exec($sql, array_merge($params, ItemGeometrySql::InsertParams($item->Geometry)));
		$id = App::Db()->lastInsertId();
		Profiling::EndTimer();
		return $id;
	}

	// El tipo no se modifica: si hubo un error se elimina el elemento y se crea de nuevo.
	public function Update(int $itemId, AnnotationItemData $item): void
	{
		Profiling::BeginTimer();
		$sql = "UPDATE annotation_item SET ani_caption = ?, ani_description = ?, ani_color = ?, ani_url = ?, ani_updated = NOW(), "
			. ItemGeometrySql::UpdateAssignments('ani', $item->Geometry) . " WHERE ani_id = ?";
		$params = [$item->Caption, $item->Description, $item->Color, $item->Url];
		$params = array_merge($params, ItemGeometrySql::InsertParams($item->Geometry), [$itemId]);
		App::Db()->exec($sql, $params);
		Profiling::EndTimer();
	}

	public function Touch(int $itemId): void
	{
		App::Db()->exec("UPDATE annotation_item SET ani_updated = NOW() WHERE ani_id = ?", [$itemId]);
	}

	public function Delete(int $itemId): void
	{
		App::Db()->exec("DELETE FROM annotation_item WHERE ani_id = ?", [$itemId]);
	}
}
