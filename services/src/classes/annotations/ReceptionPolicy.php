<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Política de recepción de comentarios de una cartografía. Por defecto está deshabilitada.
class ReceptionPolicy
{
	private bool $enabled;
	private array $types;
	private bool $notifyByEmail;

	public function __construct(bool $enabled, array $types, bool $notifyByEmail)
	{
		$this->enabled = $enabled;
		$this->types = AnnotationTypes::Normalize($types);
		foreach ($this->types as $type)
		{
			if (in_array($type, AnnotationTypes::Receivable(), true) == false)
				throw new PublicException('La recepción no admite elementos de este tipo.');
		}
		$this->notifyByEmail = $notifyByEmail;
	}

	public static function Disabled(): ReceptionPolicy
	{
		return new ReceptionPolicy(false, self::DefaultTypes(), false);
	}

	public static function DefaultTypes(): array
	{
		return [AnnotationTypes::MARKER, AnnotationTypes::COMMENT];
	}

	public static function FromClient($data): ReceptionPolicy
	{
		if (is_array($data) == false)
			throw new PublicException('La política de recepción no es válida.');
		$enabled = self::ReadFlag($data, 'Enabled');
		$notify = self::ReadFlag($data, 'NotifyByEmail');
		if (isset($data['Types']) == false || is_array($data['Types']) == false)
			throw new PublicException('Deben indicarse los tipos habilitados.');
		$policy = new ReceptionPolicy($enabled, $data['Types'], $notify);
		if ($policy->enabled && count($policy->types) == 0)
			throw new PublicException('Para habilitar la recepción debe haber al menos un tipo habilitado.');
		return $policy;
	}

	private static function ReadFlag(array $data, string $key): bool
	{
		if (isset($data[$key]) == false || is_bool($data[$key]) == false)
			throw new PublicException('La política de recepción no es válida.');
		return $data[$key];
	}

	public function Enabled(): bool
	{
		return $this->enabled;
	}

	public function Types(): array
	{
		return $this->types;
	}

	public function NotifyByEmail(): bool
	{
		return $this->notifyByEmail;
	}

	public function AllowsType(string $type): bool
	{
		return $this->enabled && in_array($type, $this->types, true);
	}

	public function ToArray(): array
	{
		return ['Enabled' => $this->enabled, 'Types' => $this->types, 'NotifyByEmail' => $this->notifyByEmail];
	}
}
