<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Serializa los elementos de una lista (filas del modelo: Type, Caption, Description y Geometry GeoJSON).
// El CSV solo admite marcadores y comentarios; GeoJSON y KML admiten todos los tipos. Ningún formato declara el tipo: lo define la lista.
class AnnotationExporter
{
	public static function Export(string $format, string $listName, array $items): array
	{
		if ($format === AnnotationImporter::GEOJSON)
			return self::File($listName, 'geojson', 'application/geo+json', self::GeoJson($items));
		if ($format === AnnotationImporter::KML)
			return self::File($listName, 'kml', 'application/vnd.google-earth.kml+xml', self::Kml($listName, $items));
		if ($format === AnnotationImporter::CSV)
			return self::File($listName, 'csv', 'text/csv', self::Csv($items));
		throw new PublicException('El formato de exportación no es válido.');
	}

	private static function File(string $listName, string $extension, string $mimeType, string $content): array
	{
		return ['FileName' => self::SafeFileName($listName) . '.' . $extension, 'MimeType' => $mimeType, 'Content' => $content];
	}

	public static function SafeFileName(string $name): string
	{
		$safe = preg_replace('/[^A-Za-z0-9_-]+/', '_', strtr($name, ['á' => 'a', 'é' => 'e', 'í' => 'i', 'ó' => 'o', 'ú' => 'u', 'ñ' => 'n',
			'Á' => 'A', 'É' => 'E', 'Í' => 'I', 'Ó' => 'O', 'Ú' => 'U', 'Ñ' => 'N']));
		$safe = trim($safe, '_');
		if ($safe === '')
			return 'anotaciones';
		return $safe;
	}

	private static function GeoJson(array $items): string
	{
		$features = [];
		foreach ($items as $item)
		{
			$features[] = [
				'type' => 'Feature',
				'geometry' => $item['Geometry'],
				'properties' => [
					'title' => $item['Caption'],
					'description' => $item['Description']
				]
			];
		}
		return json_encode(['type' => 'FeatureCollection', 'features' => $features], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
	}



	private static function Kml(string $listName, array $items): string
	{
		$document = new \DOMDocument('1.0', 'UTF-8');
		$document->formatOutput = true;
		$kml = $document->createElementNS('http://www.opengis.net/kml/2.2', 'kml');
		$document->appendChild($kml);
		$container = $document->createElement('Document');
		$kml->appendChild($container);
		$container->appendChild($document->createElement('name', htmlspecialchars($listName, ENT_XML1)));
		foreach ($items as $item)
		{
			$container->appendChild(self::Placemark($document, $item));
		}
		return $document->saveXML();
	}

	private static function Placemark(\DOMDocument $document, array $item): \DOMElement
	{
		$placemark = $document->createElement('Placemark');
		$placemark->appendChild($document->createElement('name', htmlspecialchars($item['Caption'], ENT_XML1)));
		$placemark->appendChild($document->createElement('description', htmlspecialchars($item['Description'], ENT_XML1)));
		$placemark->appendChild(self::KmlGeometry($document, $item['Geometry']));
		return $placemark;
	}

	private static function KmlGeometry(\DOMDocument $document, array $geometry): \DOMElement
	{
		if ($geometry['type'] === 'Point')
			return self::Shape($document, 'Point', [$geometry['coordinates']]);
		if ($geometry['type'] === 'LineString')
			return self::Shape($document, 'LineString', $geometry['coordinates']);
		$polygon = $document->createElement('Polygon');
		$outer = $document->createElement('outerBoundaryIs');
		$ring = $document->createElement('LinearRing');
		$ring->appendChild(self::CoordinatesNode($document, $geometry['coordinates'][0]));
		$outer->appendChild($ring);
		$polygon->appendChild($outer);
		return $polygon;
	}

	private static function Shape(\DOMDocument $document, string $name, array $positions): \DOMElement
	{
		$shape = $document->createElement($name);
		$shape->appendChild(self::CoordinatesNode($document, $positions));
		return $shape;
	}

	private static function CoordinatesNode(\DOMDocument $document, array $positions): \DOMElement
	{
		$texts = [];
		foreach ($positions as $position)
		{
			$texts[] = self::Number($position[0]) . ',' . self::Number($position[1]);
		}
		return $document->createElement('coordinates', implode(' ', $texts));
	}

	private static function Number(float $value): string
	{
		return rtrim(rtrim(number_format($value, 9, '.', ''), '0'), '.');
	}

	private static function Csv(array $items): string
	{
		$stream = fopen('php://memory', 'w+');
		fputcsv($stream, ['titulo', 'comentario', 'lat', 'lon']);
		$written = 0;
		foreach ($items as $item)
		{
			if ($item['Geometry']['type'] === 'Point')
			{
				fputcsv($stream, [$item['Caption'], $item['Description'],
					self::Number($item['Geometry']['coordinates'][1]), self::Number($item['Geometry']['coordinates'][0])]);
				$written++;
			}
		}
		if ($written == 0)
		{
			fclose($stream);
			throw new PublicException('La lista no tiene marcadores ni comentarios para exportar en CSV.');
		}
		rewind($stream);
		$content = stream_get_contents($stream);
		fclose($stream);
		return $content;
	}
}
