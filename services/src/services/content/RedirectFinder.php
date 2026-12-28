<?php

namespace helena\services\content;

use helena\classes\App;
use minga\framework\Params;
use minga\framework\Profiling;

class RedirectFinder
{
	/** Destino de una dirección anterior, con los parámetros del pedido, o null. */
	public static function Find(string $requestPath, string $queryString) : ?string
	{
		Profiling::BeginTimer();
		$target = App::Db()->fetchScalarNullable("SELECT crd_target FROM content_redirect WHERE crd_source = ?",
			[trim($requestPath, '/')]);
		if ($target === null)
		{
			Profiling::EndTimer();
			return null;
		}
		if ($queryString === '')
		{
			Profiling::EndTimer();
			return $target;
		}
		if (str_contains($target, '?'))
		{
			$result = $target . '&' . $queryString;
			Profiling::EndTimer();
			return $result;
		}
		$result = $target . '?' . $queryString;
		Profiling::EndTimer();
		return $result;
	}

	public static function PermanentRedirect(string $target)
	{
		// El servidor principal sigue solo los 301: con 308 la redirección le llega para reenviarla.
		if (Params::SafeServer('HTTP_INTERNAL') === '1')
			return App::Redirect($target, 308);
		return App::Redirect($target, 301);
	}
}
