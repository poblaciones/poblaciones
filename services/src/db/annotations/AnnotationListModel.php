<?php

namespace helena\db\annotations;

use helena\classes\App;
use helena\classes\annotations\AnnotationRoles;
use minga\framework\Profiling;

class AnnotationListModel
{
	// anl_work_id guarda el id publicado: el nombre sale de la cartografía publicada, si todavía existe.
	private const WORK_NAME_JOIN = " LEFT JOIN work ON wrk_id = anl_work_id LEFT JOIN metadata ON met_id = wrk_metadata_id ";

	public function ItemCount(int $listId): int
	{
		return intval(App::Db()->fetchScalar("SELECT COUNT(*) FROM annotation_item WHERE ani_list_id = ?", [$listId]));
	}

	public function Owner(int $listId): array
	{
		Profiling::BeginTimer();
		$sql = "SELECT usr_email AS Email, TRIM(CONCAT(usr_firstname, ' ', COALESCE(usr_lastname, ''))) AS Name
				FROM annotation_list JOIN user ON usr_id = anl_user_id
				WHERE anl_id = ?";
		$row = App::Db()->fetchAssoc($sql, [$listId]);
		Profiling::EndTimer();
		return $row;
	}

	public function Insert(int $ownerId, string $caption, ?int $workId, string $type, ?string $color): int
	{
		Profiling::BeginTimer();
		$sql = "INSERT INTO annotation_list (anl_user_id, anl_caption, anl_work_id, anl_type, anl_color, anl_created, anl_updated)
				VALUES (?, ?, ?, ?, ?, NOW(), NOW())";
		App::Db()->exec($sql, [$ownerId, $caption, $workId, $type, $color]);
		$id = App::Db()->lastInsertId();
		Profiling::EndTimer();
		return $id;
	}

	public function Update(int $listId, string $caption, ?int $workId, string $type, ?string $color): void
	{
		Profiling::BeginTimer();
		$sql = "UPDATE annotation_list SET anl_caption = ?, anl_work_id = ?, anl_type = ?, anl_color = ?, anl_updated = NOW()
				WHERE anl_id = ?";
		App::Db()->exec($sql, [$caption, $workId, $type, $color, $listId]);
		Profiling::EndTimer();
	}

	public function Touch(int $listId): void
	{
		App::Db()->exec("UPDATE annotation_list SET anl_updated = NOW() WHERE anl_id = ?", [$listId]);
	}

	public function Delete(int $listId): void
	{
		Profiling::BeginTimer();
		App::Db()->exec("DELETE FROM annotation_list WHERE anl_id = ?", [$listId]);
		Profiling::EndTimer();
	}

	public function Find(int $listId): ?array
	{
		Profiling::BeginTimer();
		$sql = "SELECT anl_id AS Id, anl_user_id AS OwnerId, anl_caption AS Caption, anl_work_id AS WorkId,
					anl_type AS Type, anl_color AS Color, met_title AS WorkName
				FROM annotation_list " . self::WORK_NAME_JOIN . " WHERE anl_id = ?";
		$row = App::Db()->fetchAssoc($sql, [$listId]);
		Profiling::EndTimer();
		return $row;
	}

	// Listas propias y compartidas con la cuenta, con su nivel de acceso y la cantidad de elementos.
	public function ListsForUser(int $userId): array
	{
		Profiling::BeginTimer();
		$count = "(SELECT COUNT(*) FROM annotation_item WHERE ani_list_id = anl_id)";
		$sql = "SELECT anl_id AS Id, anl_caption AS Caption, anl_work_id AS WorkId, anl_type AS Type, anl_color AS Color,
					met_title AS WorkName, '" . AnnotationRoles::ADMIN . "' AS Role, 1 AS IsOwner, '' AS OwnerName, " . $count . " AS ItemCount
				FROM annotation_list " . self::WORK_NAME_JOIN . " WHERE anl_user_id = ?
				UNION ALL
				SELECT anl_id, anl_caption, anl_work_id, anl_type, anl_color, met_title, alp_role, 0,
					TRIM(CONCAT(usr_firstname, ' ', COALESCE(usr_lastname, ''))), " . $count . "
				FROM annotation_list_permission
				JOIN annotation_list ON anl_id = alp_list_id
				JOIN user ON usr_id = anl_user_id " . self::WORK_NAME_JOIN . "
				WHERE alp_user_id = ?
				ORDER BY Caption";
		$rows = App::Db()->fetchAll($sql, [$userId, $userId]);
		Profiling::EndTimer();
		return $rows;
	}

	// Nivel de acceso de una cuenta sobre una lista: dueña administra; si no, el de su membresía.
	public function RoleOf(int $listId, int $userId): ?string
	{
		Profiling::BeginTimer();
		$sql = "SELECT CASE WHEN anl_user_id = ? THEN '" . AnnotationRoles::ADMIN . "' ELSE alp_role END
				FROM annotation_list
				LEFT JOIN annotation_list_permission ON alp_list_id = anl_id AND alp_user_id = ?
				WHERE anl_id = ?";
		$role = App::Db()->fetchScalarNullable($sql, [$userId, $userId, $listId]);
		Profiling::EndTimer();
		return $role;
	}

	public function Permissions(int $listId): array
	{
		Profiling::BeginTimer();
		$sql = "SELECT alp_user_id AS UserId, usr_email AS Email,
					TRIM(CONCAT(usr_firstname, ' ', COALESCE(usr_lastname, ''))) AS Name, alp_role AS Role
				FROM annotation_list_permission JOIN user ON usr_id = alp_user_id
				WHERE alp_list_id = ?
				ORDER BY usr_email";
		$rows = App::Db()->fetchAll($sql, [$listId]);
		Profiling::EndTimer();
		return $rows;
	}

	public function PermissionRole(int $listId, int $userId): ?string
	{
		$sql = "SELECT alp_role FROM annotation_list_permission WHERE alp_list_id = ? AND alp_user_id = ?";
		return App::Db()->fetchScalarNullable($sql, [$listId, $userId]);
	}

	public function SetPermission(int $listId, int $userId, string $role): void
	{
		Profiling::BeginTimer();
		$sql = "INSERT INTO annotation_list_permission (alp_list_id, alp_user_id, alp_role) VALUES (?, ?, ?)
				ON DUPLICATE KEY UPDATE alp_role = VALUES(alp_role)";
		App::Db()->exec($sql, [$listId, $userId, $role]);
		Profiling::EndTimer();
	}

	public function RemovePermission(int $listId, int $userId): void
	{
		App::Db()->exec("DELETE FROM annotation_list_permission WHERE alp_list_id = ? AND alp_user_id = ?", [$listId, $userId]);
	}
}
