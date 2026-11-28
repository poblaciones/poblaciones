<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Mismos niveles que las cartografías: V consulta, E edita, A administra.
class AnnotationRoles
{
	public const VIEW = 'V';
	public const EDIT = 'E';
	public const ADMIN = 'A';

	public static function IsValid(string $role): bool
	{
		return $role === self::VIEW || $role === self::EDIT || $role === self::ADMIN;
	}

	public static function Check(string $role): void
	{
		if (self::IsValid($role) == false)
			throw new PublicException('El nivel de acceso no es válido.');
	}

	public static function CanView(?string $role): bool
	{
		return $role !== null;
	}

	public static function CanEdit(?string $role): bool
	{
		return $role === self::EDIT || $role === self::ADMIN;
	}

	public static function CanAdminister(?string $role): bool
	{
		return $role === self::ADMIN;
	}

	// Vocabulario del visor: view, edit, admin, y owner para quien es dueño de la lista.
	public static function FromClient($role): string
	{
		if ($role === 'view')
			return self::VIEW;
		if ($role === 'edit')
			return self::EDIT;
		if ($role === 'admin')
			return self::ADMIN;
		throw new PublicException('El nivel de acceso no es válido.');
	}

	public static function ToClient(string $role, bool $isOwner): string
	{
		if ($isOwner)
			return 'owner';
		self::Check($role);
		if ($role === self::EDIT)
			return 'edit';
		if ($role === self::ADMIN)
			return 'admin';
		return 'view';
	}

	// Quien ya tiene un nivel mayor no lo pierde al ser invitado con uno menor.
	public static function Highest(?string $first, ?string $second): ?string
	{
		if ($first === self::ADMIN || $second === self::ADMIN)
			return self::ADMIN;
		if ($first === self::EDIT || $second === self::EDIT)
			return self::EDIT;
		if ($first === self::VIEW || $second === self::VIEW)
			return self::VIEW;
		return null;
	}
}
