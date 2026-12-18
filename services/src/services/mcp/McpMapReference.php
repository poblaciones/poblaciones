<?php

namespace helena\services\mcp;

/**
 * Id de cartografía según la referencia del usuario. No visita la dirección ni decide si es pública.
 */
class McpMapReference
{
	// Protocolo y servidor, opcionales: el número solo cuenta si la ruta empieza justo después de ellos.
	private const HOST = '(?:https?://)?(?:[^/\s?#]+/)?';

	private const ID = '(\d{1,9})';

	private const TAIL = '(?:[/?#]\S*)?';

	public static function Parse(string $reference, string $naan): int
	{
		$reference = trim($reference);
		if (self::IsBoundary($reference))
			throw new McpToolException('La referencia «' . $reference . '» es de una delimitación, no de una cartografía. '
				. 'Las delimitaciones se consultan con get_catalog y describe_boundary.');
		$patterns = [
			'^@?' . self::ID . '$',
			'^' . self::HOST . '@' . self::ID . self::TAIL . '$',
			'^' . self::HOST . 'map/' . self::ID . self::TAIL . '$'
		];
		if ($naan !== '')
			$patterns[] = '^' . self::HOST . 'ark:/' . preg_quote($naan, '~') . '/' . self::ID . self::TAIL . '$';
		foreach ($patterns as $pattern)
		{
			if (preg_match('~' . $pattern . '~i', $reference, $matches) === 1)
				return intval($matches[1]);
		}
		throw new McpToolException('No se reconoce «' . $reference . '» como referencia a una cartografía. Pedir al usuario '
			. 'su ruta estable (https://poblaciones.org/@número), su ARK, su dirección en el visor (/map/número) o su número.');
	}

	private static function IsBoundary(string $reference): bool
	{
		return preg_match('~(^|/@|/map/|ark:/\d+/)b\d+([/?#]|$)~i', $reference) === 1;
	}
}
