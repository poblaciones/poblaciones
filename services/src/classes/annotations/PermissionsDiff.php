<?php

namespace helena\classes\annotations;

// Diferencia entre las personas con acceso a una lista y las que pide el cliente al guardarla.
// Los dos arreglos son correo (en minúsculas) => nivel.
class PermissionsDiff
{
	public array $Add = [];
	public array $Change = [];
	public array $Remove = [];

	public static function Compute(array $current, array $desired): PermissionsDiff
	{
		$diff = new PermissionsDiff();
		foreach ($desired as $email => $role)
		{
			if (isset($current[$email]) == false)
				$diff->Add[$email] = $role;
			else if ($current[$email] !== $role)
				$diff->Change[$email] = $role;
		}
		foreach ($current as $email => $role)
		{
			if (isset($desired[$email]) == false)
				$diff->Remove[] = $email;
		}
		return $diff;
	}

	public function IsEmpty(): bool
	{
		return count($this->Add) == 0 && count($this->Change) == 0 && count($this->Remove) == 0;
	}
}
