<?php

namespace helena\services\content;

use helena\classes\App;

class RedirectFinder
{
	/** Destino de una dirección anterior, con los parámetros del pedido, o null. */
	public static function Find(string $requestPath, string $queryString) : ?string
	{
		$target = App::Db()->fetchScalarNullable("SELECT crd_target FROM content_redirect WHERE crd_source = ?",
			[trim($requestPath, '/')]);
		if ($target === null)
			return null;
		if ($queryString === '')
			return $target;
		if (str_contains($target, '?'))
			return $target . '&' . $queryString;
		return $target . '?' . $queryString;
	}
}
