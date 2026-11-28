<?php

namespace helena\classes;

use minga\framework\PublicException;

// Clave de una preferencia de usuario guardada desde el cliente (tabla user_setting).
class UserSettingKey
{
	public const MAX_LENGTH = 100;

	public static function Check($key): string
	{
		if (is_string($key) == false || $key === '')
			throw new PublicException('La clave de la preferencia es obligatoria.');
		if (strlen($key) > self::MAX_LENGTH)
			throw new PublicException('La clave de la preferencia es demasiado larga.');
		if (preg_match('/^[A-Za-z0-9_\-]+$/', $key) !== 1)
			throw new PublicException('La clave de la preferencia solo admite letras, números, guion y guion bajo.');
		return $key;
	}
}
