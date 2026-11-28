<?php

namespace helena\classes\annotations\import;

use minga\framework\PublicException;

// Lee un KML. Cada Placemark es una fila; se admiten Point, LineString y Polygon sin huecos.
class KmlImportReader
{
	public static function Read(string $content): array
	{
		$document = self::Load($content);
		$rows = [];
		$number = 1;
		foreach ($document->getElementsByTagName('Placemark') as $placemark)
		{
			$rows[] = self::ReadPlacemark($number, $placemark);
			$number++;
		}
		return $rows;
	}

	private static function Load(string $content): \DOMDocument
	{
		$document = new \DOMDocument();
		$previous = libxml_use_internal_errors(true);
		$loaded = $document->loadXML($content, LIBXML_NONET | LIBXML_NOBLANKS);
		libxml_clear_errors();
		libxml_use_internal_errors($previous);
		if ($loaded == false)
			throw new PublicException('El archivo no es un KML válido.');
		return $document;
	}

	private static function ReadPlacemark(int $row, \DOMElement $placemark): ImportRow
	{
		if (self::HasChild($placemark, 'MultiGeometry'))
			return ImportRow::Invalid($row, 'Las geometrías múltiples no están admitidas.');
		$polygon = self::FirstChild($placemark, 'Polygon');
		if ($polygon !== null)
			return self::ReadPolygon($row, $placemark, $polygon);
		$line = self::FirstChild($placemark, 'LineString');
		if ($line !== null)
			return self::ReadShape($row, $placemark, 'LineString', self::Positions($line));
		$point = self::FirstChild($placemark, 'Point');
		if ($point !== null)
			return self::ReadPoint($row, $placemark, $point);
		return ImportRow::Invalid($row, 'El elemento no tiene geometría.');
	}

	private static function ReadPoint(int $row, \DOMElement $placemark, \DOMElement $point): ImportRow
	{
		$positions = self::Positions($point);
		if ($positions === null || count($positions) != 1)
			return ImportRow::Invalid($row, 'El marcador no tiene coordenadas válidas.');
		return self::Build($row, $placemark, ['type' => 'Point', 'coordinates' => $positions[0]]);
	}

	private static function ReadPolygon(int $row, \DOMElement $placemark, \DOMElement $polygon): ImportRow
	{
		if (self::HasChild($polygon, 'innerBoundaryIs'))
			return ImportRow::Invalid($row, 'La zona tiene huecos, que no están admitidos.');
		$outer = self::FirstChild($polygon, 'outerBoundaryIs');
		if ($outer === null)
			return ImportRow::Invalid($row, 'La zona no tiene contorno exterior.');
		$positions = self::Positions($outer);
		return self::ReadShape($row, $placemark, 'Polygon', $positions);
	}

	private static function ReadShape(int $row, \DOMElement $placemark, string $geoJsonType, ?array $positions): ImportRow
	{
		if ($positions === null)
			return ImportRow::Invalid($row, 'Las coordenadas no son válidas.');
		$coordinates = $positions;
		if ($geoJsonType === 'Polygon')
			$coordinates = [$positions];
		return self::Build($row, $placemark, ['type' => $geoJsonType, 'coordinates' => $coordinates]);
	}

	private static function Build(int $row, \DOMElement $placemark, array $geometry): ImportRow
	{
		return ImportRow::Valid($row, [
			'Caption' => self::ChildText($placemark, 'name'),
			'Description' => trim(strip_tags(self::ChildText($placemark, 'description'))),

			'Geometry' => $geometry
		]);
	}

	// Posiciones [lon, lat] del primer elemento coordinates dentro de $container, o null si alguna no es válida.
	private static function Positions(\DOMElement $container): ?array
	{
		$node = $container->getElementsByTagName('coordinates')->item(0);
		if ($node === null)
			return null;
		$positions = [];
		foreach (preg_split('/\s+/', trim($node->textContent)) as $token)
		{
			if ($token !== '')
			{
				$parts = explode(',', $token);
				if (count($parts) < 2 || is_numeric($parts[0]) == false || is_numeric($parts[1]) == false)
					return null;
				$positions[] = [floatval($parts[0]), floatval($parts[1])];
			}
		}
		return $positions;
	}

	private static function FirstChild(\DOMElement $element, string $name): ?\DOMElement
	{
		$found = $element->getElementsByTagName($name)->item(0);
		return $found;
	}

	private static function HasChild(\DOMElement $element, string $name): bool
	{
		return $element->getElementsByTagName($name)->length > 0;
	}

	private static function ChildText(\DOMElement $element, string $name): string
	{
		$child = self::FirstChild($element, $name);
		if ($child === null)
			return '';
		return trim($child->textContent);
	}
}
