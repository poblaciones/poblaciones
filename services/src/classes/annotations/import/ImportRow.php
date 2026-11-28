<?php

namespace helena\classes\annotations\import;

// Resultado de leer una fila del archivo: los datos en formato del cliente o el motivo por el que no se pudo leer.
class ImportRow
{
	public int $Row;
	public ?array $Data;
	public ?string $Error;

	private function __construct(int $row, ?array $data, ?string $error)
	{
		$this->Row = $row;
		$this->Data = $data;
		$this->Error = $error;
	}

	public static function Valid(int $row, array $data): ImportRow
	{
		return new ImportRow($row, $data, null);
	}

	public static function Invalid(int $row, string $error): ImportRow
	{
		return new ImportRow($row, null, $error);
	}

	public function IsValid(): bool
	{
		return $this->Error === null;
	}
}
