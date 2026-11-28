<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

class AnnotationTypes
{
	public const MARKER = 'MARKER';
	public const LINE = 'LINE';
	public const POLYGON = 'POLYGON';
	public const COMMENT = 'COMMENT';
	public const VIEW = 'VIEW';

	private const SEPARATOR = ',';

	public static function All(): array
	{
		return [self::MARKER, self::LINE, self::POLYGON, self::COMMENT, self::VIEW];
	}

	// Las vistas guardan una dirección del visor, no una forma sobre el mapa.
	public static function HasGeometry(string $type): bool
	{
		return $type !== self::VIEW;
	}

	// Lo que puede enviar un visitante a una cartografía: solo elementos con forma sobre el mapa.
	public static function Receivable(): array
	{
		return [self::MARKER, self::LINE, self::POLYGON, self::COMMENT];
	}

	public static function IsValid(string $type): bool
	{
		return in_array($type, self::All(), true);
	}

	public static function Check(string $type): void
	{
		if (self::IsValid($type) == false)
			throw new PublicException('El tipo de elemento no es válido.');
	}

	// Los tipos se guardan como texto separado por comas, en el orden canónico.
	public static function Serialize(array $types): string
	{
		$selected = [];
		foreach (self::All() as $type)
		{
			if (in_array($type, $types, true))
				$selected[] = $type;
		}
		return implode(self::SEPARATOR, $selected);
	}

	public static function Parse(string $serialized): array
	{
		if ($serialized === '')
			return [];
		$types = [];
		foreach (explode(self::SEPARATOR, $serialized) as $type)
		{
			self::Check($type);
			$types[] = $type;
		}
		return $types;
	}

	// Valida un arreglo recibido del cliente y devuelve los tipos en orden canónico.
	public static function Normalize(array $types): array
	{
		foreach ($types as $type)
		{
			if (is_string($type) == false)
				throw new PublicException('El tipo de elemento no es válido.');
			self::Check($type);
		}
		return self::Parse(self::Serialize($types));
	}
}
