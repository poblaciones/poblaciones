<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Datos validados de un elemento (anotación o comentario recibido) enviados por el cliente.
class AnnotationItemData
{
	public const MAX_CAPTION = 255;
	public const MAX_DESCRIPTION = 4000;

	public string $Type;
	public string $Caption;
	public string $Description;
	public ?string $Color;
	public ?AnnotationGeometry $Geometry;
	public ?string $Url;

	private function __construct()
	{
	}

	// $allowedTypes: tipos que admite el destino (lista o política de recepción).
	public static function FromClient($data, array $allowedTypes): AnnotationItemData
	{
		if (is_array($data) == false)
			throw new PublicException('Los datos del elemento no son válidos.');
		$item = new AnnotationItemData();
		$item->Type = self::ReadType($data, $allowedTypes);
		$item->Caption = self::ReadCaption($data);
		$item->Description = self::ReadDescription($data);
		$item->Color = self::ReadColor($data);
		$item->Geometry = null;
		$item->Url = null;
		if (AnnotationTypes::HasGeometry($item->Type))
			$item->Geometry = AnnotationGeometry::FromGeoJson(self::ReadGeometry($data), $item->Type);
		else
			$item->Url = AnnotationViewUrl::Read($data['Url'] ?? null);
		return $item;
	}

	private static function ReadType(array $data, array $allowedTypes): string
	{
		if (isset($data['Type']) == false || is_string($data['Type']) == false)
			throw new PublicException('Debe indicarse el tipo de elemento.');
		AnnotationTypes::Check($data['Type']);
		if (in_array($data['Type'], $allowedTypes, true) == false)
			throw new PublicException('El destino no admite elementos de este tipo.');
		return $data['Type'];
	}

	private static function ReadCaption(array $data): string
	{
		if (isset($data['Caption']) == false || is_string($data['Caption']) == false)
			throw new PublicException('Debe indicarse el título del elemento.');
		$caption = trim($data['Caption']);
		if ($caption === '')
			throw new PublicException('Debe indicarse el título del elemento.');
		if (mb_strlen($caption) > self::MAX_CAPTION)
			throw new PublicException('El título del elemento supera los ' . self::MAX_CAPTION . ' caracteres.');
		return $caption;
	}

	private static function ReadDescription(array $data): string
	{
		if (isset($data['Description']) == false)
			return '';
		if (is_string($data['Description']) == false)
			throw new PublicException('El comentario del elemento no es válido.');
		$description = trim($data['Description']);
		if (mb_strlen($description) > self::MAX_DESCRIPTION)
			throw new PublicException('El comentario del elemento supera los ' . self::MAX_DESCRIPTION . ' caracteres.');
		return $description;
	}

	private static function ReadColor(array $data): ?string
	{
		if (isset($data['Color']) == false || $data['Color'] === '')
			return null;
		if (is_string($data['Color']) == false || preg_match('/^[0-9a-fA-F]{6}$/', $data['Color']) !== 1)
			throw new PublicException('El color del elemento debe ser un valor hexadecimal de seis dígitos.');
		return strtolower($data['Color']);
	}

	private static function ReadGeometry(array $data)
	{
		if (isset($data['Geometry']) == false)
			throw new PublicException('Debe indicarse la geometría del elemento.');
		return $data['Geometry'];
	}
}
