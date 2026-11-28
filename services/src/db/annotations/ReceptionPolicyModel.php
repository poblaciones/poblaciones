<?php

namespace helena\db\annotations;

use helena\classes\App;
use helena\classes\annotations\AnnotationTypes;
use helena\classes\annotations\ReceptionPolicy;
use minga\framework\Profiling;

class ReceptionPolicyModel
{
	// Sin fila, la recepción está deshabilitada.
	public function Get(int $workId): ReceptionPolicy
	{
		Profiling::BeginTimer();
		$sql = "SELECT rcp_enabled, rcp_types, rcp_notify_email FROM work_reception WHERE rcp_work_id = ?";
		$row = App::Db()->fetchAssoc($sql, [$workId]);
		$policy = ReceptionPolicy::Disabled();
		if ($row !== null)
			$policy = new ReceptionPolicy($row['rcp_enabled'] == 1, AnnotationTypes::Parse($row['rcp_types']), $row['rcp_notify_email'] == 1);
		Profiling::EndTimer();
		return $policy;
	}

	public function Save(int $workId, ReceptionPolicy $policy): void
	{
		Profiling::BeginTimer();
		$sql = "INSERT INTO work_reception (rcp_work_id, rcp_enabled, rcp_types, rcp_notify_email) VALUES (?, ?, ?, ?)
				ON DUPLICATE KEY UPDATE rcp_enabled = VALUES(rcp_enabled), rcp_types = VALUES(rcp_types),
					rcp_notify_email = VALUES(rcp_notify_email)";
		$params = [$workId, intval($policy->Enabled()), AnnotationTypes::Serialize($policy->Types()), intval($policy->NotifyByEmail())];
		App::Db()->exec($sql, $params);
		Profiling::EndTimer();
	}

	// Cuentas con permiso de administración sobre la cartografía: reciben el aviso por correo.
	public function AdministratorEmails(int $workId): array
	{
		$sql = "SELECT DISTINCT usr_email FROM draft_work_permission JOIN user ON usr_id = wkp_user_id
				WHERE wkp_work_id = ? AND wkp_permission = 'A'";
		return App::Db()->fetchAllColumn($sql, [$workId]);
	}
}
