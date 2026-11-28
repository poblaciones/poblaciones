<?php

namespace helena\classes\annotations\import;

use minga\framework\PublicException;

// Lee un CSV de puntos con encabezado: el tipo lo impone la lista destino. La primera fila es el encabezado (fila 1).
class CsvImportReader
{
	private const COLUMNS = [
		'Caption' => ['titulo', 'title', 'nombre', 'name'],
		'Description' => ['comentario', 'descripcion', 'description'],
		'Lat' => ['lat', 'latitud', 'latitude'],
		'Lon' => ['lon', 'lng', 'longitud', 'longitude']
	];

	public static function Read(string $content): array
	{
		$lines = self::Lines($content);
		if (count($lines) == 0)
			throw new PublicException('El archivo está vacío.');
		$delimiter = self::DetectDelimiter($lines[0]);
		$columns = self::MapColumns(str_getcsv($lines[0], $delimiter));
		$rows = [];
		for ($n = 1; $n < count($lines); $n++)
		{
			if (trim($lines[$n]) !== '')
				$rows[] = self::ReadLine($n + 1, str_getcsv($lines[$n], $delimiter), $columns, $delimiter);
		}
		return $rows;
	}

	private static function Lines(string $content): array
	{
		$content = preg_replace('/^\xEF\xBB\xBF/', '', $content);
		return preg_split('/\r\n|\r|\n/', $content);
	}

	private static function DetectDelimiter(string $header): string
	{
		if (substr_count($header, ';') > substr_count($header, ','))
			return ';';
		return ',';
	}

	// Devuelve nombre de campo => posición de la columna.
	private static function MapColumns(array $header): array
	{
		$found = [];
		foreach ($header as $position => $name)
		{
			$normalized = self::NormalizeName($name);
			foreach (self::COLUMNS as $field => $aliases)
			{
				if (in_array($normalized, $aliases, true) && isset($found[$field]) == false)
					$found[$field] = $position;
			}
		}
		if (isset($found['Lat']) == false || isset($found['Lon']) == false)
			throw new PublicException('Faltan las columnas de latitud y longitud.');
		if (isset($found['Caption']) == false)
			throw new PublicException('Falta la columna de título.');
		return $found;
	}

	private static function NormalizeName($name): string
	{
		$name = mb_strtolower(trim((string)$name));
		return strtr($name, ['á' => 'a', 'é' => 'e', 'í' => 'i', 'ó' => 'o', 'ú' => 'u', 'ñ' => 'n']);
	}

	private static function ReadLine(int $row, array $cells, array $columns, string $delimiter): ImportRow
	{
		$lat = self::ReadNumber(self::Cell($cells, $columns, 'Lat'), $delimiter);
		$lon = self::ReadNumber(self::Cell($cells, $columns, 'Lon'), $delimiter);
		if ($lat === null || $lon === null)
			return ImportRow::Invalid($row, 'La latitud y la longitud deben ser numéricas.');
		return ImportRow::Valid($row, [
			'Caption' => self::Cell($cells, $columns, 'Caption'),
			'Description' => self::Cell($cells, $columns, 'Description'),
			'Geometry' => ['type' => 'Point', 'coordinates' => [$lon, $lat]]
		]);
	}

	private static function Cell(array $cells, array $columns, string $field): string
	{
		if (isset($columns[$field]) == false)
			return '';
		if (isset($cells[$columns[$field]]) == false)
			return '';
		return trim((string)$cells[$columns[$field]]);
	}

	// Con delimitador «;» se admite la coma decimal.
	private static function ReadNumber(string $text, string $delimiter): ?float
	{
		if ($delimiter === ';')
			$text = str_replace(',', '.', $text);
		if (is_numeric($text) == false)
			return null;
		return floatval($text);
	}
}
