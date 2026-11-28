<?php

namespace helena\classes\annotations;

use helena\classes\annotations\import\CsvImportReader;
use helena\classes\annotations\import\GeoJsonImportReader;
use helena\classes\annotations\import\ImportRow;
use helena\classes\annotations\import\KmlImportReader;
use minga\framework\PublicException;

// Lee un archivo de texto (GeoJSON, KML o CSV) y valida cada fila con las mismas reglas que un elemento cargado a mano.
// El archivo no declara tipos: todas las filas toman el de la lista destino, y su geometría debe corresponderle.
// Las filas inválidas no interrumpen la lectura: se informan por número de fila para corregir el archivo.
class AnnotationImporter
{
	public const GEOJSON = 'geojson';
	public const KML = 'kml';
	public const CSV = 'csv';
	public const MAX_ROWS = 1000;
	public const MAX_BYTES = 5242880;

	public static function Formats(): array
	{
		return [self::GEOJSON, self::KML, self::CSV];
	}

	public static function Parse(string $format, string $content, string $listType): ImportResult
	{
		if (in_array($format, self::Formats(), true) == false)
			throw new PublicException('El formato de importación no es válido.');
		if (strlen($content) > self::MAX_BYTES)
			throw new PublicException('El archivo supera el tamaño máximo permitido.');
		$rows = self::ReadRows($format, $content);
		if (count($rows) == 0)
			throw new PublicException('El archivo no contiene elementos.');
		if (count($rows) > self::MAX_ROWS)
			throw new PublicException('El archivo supera las ' . self::MAX_ROWS . ' filas permitidas.');
		return self::Validate($rows, $listType);
	}

	private static function ReadRows(string $format, string $content): array
	{
		if ($format === self::GEOJSON)
			return GeoJsonImportReader::Read($content);
		if ($format === self::KML)
			return KmlImportReader::Read($content);
		return CsvImportReader::Read($content);
	}

	private static function Validate(array $rows, string $listType): ImportResult
	{
		$result = new ImportResult();
		foreach ($rows as $row)
		{
			self::ValidateRow($result, $row, $listType);
		}
		return $result;
	}

	private static function ValidateRow(ImportResult $result, ImportRow $row, string $listType): void
	{
		if ($row->IsValid() == false)
		{
			$result->AddError($row->Row, $row->Error);
			return;
		}
		try
		{
			AnnotationGeometry::CheckMatchesType($row->Data['Geometry']['type'], $listType);
			$row->Data['Type'] = $listType;
			$result->AddValid($row->Row, AnnotationItemData::FromClient($row->Data, [$listType]));
		}
		catch (PublicException $e)
		{
			$result->AddError($row->Row, $e->getMessage());
		}
	}
}
