<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Datos validados de una lista enviados por el cliente (popup «Configurar»).
class AnnotationListData
{
	public const MAX_NAME = 100;

	public string $Name;
	public string $Type;
	// Hexadecimal en minúsculas sin numeral. Nulo en las listas de comentarios: el visor les da un color fijo.
	public ?string $Color;
	public ?int $WorkId;
	// Correo (en minúsculas) => nivel (V, E o A). No incluye a la persona propietaria.
	public array $Permissions;

	private function __construct()
	{
	}

	public static function FromClient($data): AnnotationListData
	{
		if (is_array($data) == false)
			throw new PublicException('Los datos de la lista no son válidos.');
		$list = new AnnotationListData();
		$list->Name = self::ReadName($data);
		$list->Type = self::ReadType($data);
		$list->Color = self::ReadColor($data);
		$list->WorkId = self::ReadWorkId($data);
		$list->Permissions = self::ReadPermissions($data);
		return $list;
	}

	private static function ReadName(array $data): string
	{
		if (isset($data['Name']) == false || is_string($data['Name']) == false)
			throw new PublicException('El nombre de la lista es obligatorio.');
		$name = trim($data['Name']);
		if ($name === '')
			throw new PublicException('El nombre de la lista es obligatorio.');
		if (mb_strlen($name) > self::MAX_NAME)
			throw new PublicException('El nombre de la lista supera los ' . self::MAX_NAME . ' caracteres.');
		return $name;
	}

	private static function ReadType(array $data): string
	{
		if (isset($data['Type']) == false || is_string($data['Type']) == false)
			throw new PublicException('Debe indicarse el tipo de elemento de la lista.');
		AnnotationTypes::Check($data['Type']);
		return $data['Type'];
	}

	private static function ReadColor(array $data): ?string
	{
		if (isset($data['Color']) == false)
			return null;
		if (is_string($data['Color']) == false || preg_match('/^#?[0-9a-fA-F]{6}$/', $data['Color']) !== 1)
			throw new PublicException('El color de la lista no es válido.');
		return strtolower(ltrim($data['Color'], '#'));
	}

	private static function ReadWorkId(array $data): ?int
	{
		if (isset($data['WorkId']) == false)
			return null;
		if (is_int($data['WorkId']) == false || $data['WorkId'] <= 0)
			throw new PublicException('La cartografía base no es válida.');
		return $data['WorkId'];
	}

	private static function ReadPermissions(array $data): array
	{
		$permissions = [];
		if (isset($data['Permissions']) == false)
			return $permissions;
		if (is_array($data['Permissions']) == false)
			throw new PublicException('Los permisos de la lista no son válidos.');
		foreach ($data['Permissions'] as $permission)
		{
			$email = self::ReadPermissionEmail($permission);
			if (isset($permissions[$email]))
				throw new PublicException('La persona ' . $email . ' figura más de una vez.');
			if (isset($permission['Role']) == false)
				throw new PublicException('Debe indicarse el nivel de acceso de ' . $email . '.');
			$permissions[$email] = AnnotationRoles::FromClient($permission['Role']);
		}
		return $permissions;
	}

	private static function ReadPermissionEmail($permission): string
	{
		if (is_array($permission) == false || isset($permission['Identifier']) == false || is_string($permission['Identifier']) == false)
			throw new PublicException('Los permisos de la lista no son válidos.');
		$email = strtolower(trim($permission['Identifier']));
		if (filter_var($email, FILTER_VALIDATE_EMAIL) === false)
			throw new PublicException('El correo ' . $email . ' no es válido.');
		return $email;
	}
}
