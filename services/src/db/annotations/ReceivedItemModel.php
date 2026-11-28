<?php

namespace helena\db\annotations;

use helena\classes\App;
use helena\classes\annotations\AnnotationItemData;
use helena\classes\annotations\AnonymousRateLimit;
use helena\classes\annotations\ReceivedStatus;
use minga\framework\Profiling;

class ReceivedItemModel
{
	private function SelectSql(): string
	{
		return "SELECT rci_id AS Id, rci_work_id AS WorkId, rci_type AS Type, rci_caption AS Caption,
					rci_description AS Description, rci_color AS Color, " . ItemGeometrySql::SelectColumns('rci') . ",
					rci_status AS Status, rci_created AS Created, rci_updated AS Updated,
					COALESCE(NULLIF(TRIM(CONCAT(COALESCE(usr_firstname, ''), ' ', COALESCE(usr_lastname, ''))), ''), rci_author_name) AS AuthorName,
					COALESCE(usr_email, rci_author_email) AS AuthorEmail
				FROM received_item LEFT JOIN user ON usr_id = rci_author_id";
	}

	public function ItemsOfWork(int $workId, ?string $status): array
	{
		Profiling::BeginTimer();
		$sql = $this->SelectSql() . " WHERE rci_work_id = ?";
		$params = [$workId];
		if ($status !== null)
		{
			$sql .= " AND rci_status = ?";
			$params[] = $status;
		}
		$rows = App::Db()->fetchAll($sql . " ORDER BY rci_id DESC", $params);
		$items = [];
		foreach ($rows as $row)
		{
			$items[] = ItemGeometrySql::Decode($row);
		}
		Profiling::EndTimer();
		return $items;
	}

	public function StatusCounts(int $workId): array
	{
		Profiling::BeginTimer();
		$sql = "SELECT rci_status AS Status, COUNT(*) AS Total FROM received_item WHERE rci_work_id = ? GROUP BY rci_status";
		$rows = App::Db()->fetchAll($sql, [$workId]);
		$counts = [];
		foreach (ReceivedStatus::All() as $status)
		{
			$counts[$status] = 0;
		}
		foreach ($rows as $row)
		{
			$counts[$row['Status']] = intval($row['Total']);
		}
		Profiling::EndTimer();
		return $counts;
	}

	public function Find(int $itemId): ?array
	{
		Profiling::BeginTimer();
		$row = App::Db()->fetchAssoc($this->SelectSql() . " WHERE rci_id = ?", [$itemId]);
		if ($row !== null)
			$row = ItemGeometrySql::Decode($row);
		Profiling::EndTimer();
		return $row;
	}

	// $authorId es nulo si se envió sin sesión o de forma anónima; en ese caso nombre y correo son opcionales.
	public function Insert(int $workId, AnnotationItemData $item, ?int $authorId, ?string $name, ?string $email, string $senderHash): int
	{
		Profiling::BeginTimer();
		$sql = "INSERT INTO received_item (rci_work_id, rci_type, rci_caption, rci_description, rci_color, rci_status,
					rci_author_id, rci_author_name, rci_author_email, rci_sender_hash, rci_created, rci_updated,
					rci_geometry, rci_centroid, rci_length_m, rci_area_m2)
				VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), NOW(), " . ItemGeometrySql::InsertValues($item->Geometry) . ")";
		$params = [$workId, $item->Type, $item->Caption, $item->Description, $item->Color, ReceivedStatus::NEW,
					$authorId, $name, $email, $senderHash];
		App::Db()->exec($sql, array_merge($params, ItemGeometrySql::InsertParams($item->Geometry)));
		$id = App::Db()->lastInsertId();
		Profiling::EndTimer();
		return $id;
	}

	public function Update(int $itemId, AnnotationItemData $item): void
	{
		Profiling::BeginTimer();
		$sql = "UPDATE received_item SET rci_caption = ?, rci_description = ?, rci_color = ?, rci_updated = NOW(), "
			. ItemGeometrySql::UpdateAssignments('rci', $item->Geometry) . " WHERE rci_id = ?";
		$params = [$item->Caption, $item->Description, $item->Color];
		$params = array_merge($params, ItemGeometrySql::InsertParams($item->Geometry), [$itemId]);
		App::Db()->exec($sql, $params);
		Profiling::EndTimer();
	}

	public function SetStatus(int $itemId, string $status): void
	{
		App::Db()->exec("UPDATE received_item SET rci_status = ?, rci_updated = NOW() WHERE rci_id = ?", [$status, $itemId]);
	}

	public function Delete(int $itemId): void
	{
		App::Db()->exec("DELETE FROM received_item WHERE rci_id = ?", [$itemId]);
	}

	public function CountRecentBySender(string $senderHash): int
	{
		$sql = "SELECT COUNT(*) FROM received_item WHERE rci_sender_hash = ? AND rci_created > DATE_SUB(NOW(), INTERVAL ? SECOND)";
		return App::Db()->fetchScalarInt($sql, [$senderHash, AnonymousRateLimit::WINDOW_SECONDS]);
	}
}
