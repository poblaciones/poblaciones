<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

class ReceivedStatus
{
	public const NEW = 'N';
	public const SEEN = 'V';
	public const RESOLVED = 'R';

	public static function All(): array
	{
		return [self::NEW, self::SEEN, self::RESOLVED];
	}

	public static function Check(string $status): void
	{
		if (in_array($status, self::All(), true) == false)
			throw new PublicException('El estado del elemento recibido no es válido.');
	}
}
