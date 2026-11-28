<?php

namespace helena\classes\annotations;

// Límite adicional al captcha para el envío sin sesión. Valores a confirmar con el uso real.
class AnonymousRateLimit
{
	public const MAX_PER_HOUR = 10;
	public const WINDOW_SECONDS = 3600;

	public static function IsExceeded(int $recentCount): bool
	{
		return $recentCount >= self::MAX_PER_HOUR;
	}
}
