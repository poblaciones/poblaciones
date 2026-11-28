<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Dirección del visor que guarda una vista: ruta, parámetros y fragmento, sin dominio.
// Solo se admiten direcciones relativas al sitio, para que una lista compartida no pueda enviar a otro dominio.
class AnnotationViewUrl
{
	public const MAX_LENGTH = 4000;

	public static function Read($value): string
	{
		if (is_string($value) == false)
			throw new PublicException('Debe indicarse la dirección de la vista.');
		$url = trim($value);
		if ($url === '')
			throw new PublicException('Debe indicarse la dirección de la vista.');
		if (mb_strlen($url) > self::MAX_LENGTH)
			throw new PublicException('La dirección de la vista supera los ' . self::MAX_LENGTH . ' caracteres.');
		if (self::IsRelativeToSite($url) == false)
			throw new PublicException('La dirección de la vista debe ser una ruta del sitio.');
		return $url;
	}

	private static function IsRelativeToSite(string $url): bool
	{
		if (substr($url, 0, 1) !== '/')
			return false;
		$second = substr($url, 1, 1);
		if ($second === '/' || $second === '\\')
			return false;
		return preg_match('/[\x00-\x20\x7F]/', $url) !== 1;
	}
}
