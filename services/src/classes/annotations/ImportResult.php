<?php

namespace helena\classes\annotations;

// Resultado de leer un archivo de importación: elementos válidos y filas con error.
class ImportResult
{
	public const MAX_REPORTED_ERRORS = 50;
	public const SAMPLE_SIZE = 5;

	// Elementos válidos, cada uno con el número de fila de origen.
	public array $Items = [];
	// Lista de ['Row' => número, 'Message' => texto].
	public array $Errors = [];
	public int $TotalRows = 0;

	public function AddValid(int $row, AnnotationItemData $item): void
	{
		$this->Items[] = ['Row' => $row, 'Item' => $item];
		$this->TotalRows++;
	}

	public function AddError(int $row, string $message): void
	{
		$this->Errors[] = ['Row' => $row, 'Message' => $message];
		$this->TotalRows++;
	}

	public function ToPreview(): array
	{
		$sample = [];
		foreach (array_slice($this->Items, 0, self::SAMPLE_SIZE) as $entry)
		{
			$sample[] = ['Row' => $entry['Row'], 'Caption' => $entry['Item']->Caption];
		}
		return [
			'Total' => $this->TotalRows,
			'Valid' => count($this->Items),
			'ErrorCount' => count($this->Errors),
			'Errors' => array_slice($this->Errors, 0, self::MAX_REPORTED_ERRORS),
			'Sample' => $sample
		];
	}
}
