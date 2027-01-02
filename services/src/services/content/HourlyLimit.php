<?php

namespace helena\services\content;

use helena\services\mcp\McpRateLimiter;
use minga\framework\Context;
use minga\framework\IO;
use minga\framework\PublicException;
use minga\framework\Request;

/** Límite de envíos por hora y por dirección para los servicios que no exigen una cuenta. */
class HourlyLimit
{
	private const SECONDS_PER_HOUR = 3600;

	/** $key separa los contadores de cada servicio. */
	public static function Check(string $key, int $maximum, string $message) : void
	{
		$folder = Context::Paths()->GetStorageCaches() . '/' . $key;
		IO::EnsureExists($folder);
		$hour = intval(time() / self::SECONDS_PER_HOUR);
		$count = McpRateLimiter::RegisterCall($folder . '/' . sha1(Request::IP()) . '.txt', $hour);
		if ($count > $maximum)
			throw new PublicException($message);
	}
}
