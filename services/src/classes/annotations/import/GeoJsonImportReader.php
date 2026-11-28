<?php

namespace helena\classes\annotations\import;

use minga\framework\PublicException;

// Lee un GeoJSON (FeatureCollection, Feature o geometría suelta). Cada feature es una fila.
class GeoJsonImportReader
{
	private const TITLE_KEYS = ['title', 'titulo', 'name', 'nombre'];
	private const DESCRIPTION_KEYS = ['description', 'descripcion', 'comentario'];

	public static function Read(string $content): array
	{
		$document = json_decode($content, true);
		if (is_array($document) == false || isset($document['type']) == false)
			throw new PublicException('El archivo no es un GeoJSON válido.');
		$rows = [];
		$number = 1;
		foreach (self::Features($document) as $feature)
		{
			$rows[] = self::ReadFeature($number, $feature);
			$number++;
		}
		return $rows;
	}

	private static function Features(array $document): array
	{
		if ($document['type'] === 'FeatureCollection')
		{
			if (isset($document['features']) == false || is_array($document['features']) == false)
				throw new PublicException('El archivo no es un GeoJSON válido.');
			return $document['features'];
		}
		if ($document['type'] === 'Feature')
			return [$document];
		return [['type' => 'Feature', 'geometry' => $document, 'properties' => []]];
	}

	private static function ReadFeature(int $row, $feature): ImportRow
	{
		if (is_array($feature) == false || isset($feature['geometry']) == false || is_array($feature['geometry']) == false)
			return ImportRow::Invalid($row, 'El elemento no tiene geometría.');
		$geometry = $feature['geometry'];
		$properties = [];
		if (isset($feature['properties']) && is_array($feature['properties']))
			$properties = $feature['properties'];
		if (self::IsSupported($geometry) == false)
			return ImportRow::Invalid($row, self::UnsupportedMessage($geometry));
		return ImportRow::Valid($row, [
			'Caption' => self::FirstText($properties, self::TITLE_KEYS),
			'Description' => self::FirstText($properties, self::DESCRIPTION_KEYS),
			'Geometry' => $geometry
		]);
	}

	private static function IsSupported(array $geometry): bool
	{
		return isset($geometry['type']) && in_array($geometry['type'], ['Point', 'LineString', 'Polygon'], true);
	}

	private static function UnsupportedMessage(array $geometry): string
	{
		if (isset($geometry['type']) && is_string($geometry['type']))
			return 'El tipo de geometría ' . $geometry['type'] . ' no está admitido. Se admiten Point, LineString y Polygon.';
		return 'El elemento no tiene geometría.';
	}

	private static function FirstText(array $properties, array $keys): string
	{
		foreach ($keys as $key)
		{
			if (isset($properties[$key]) && is_scalar($properties[$key]))
				return trim((string)$properties[$key]);
		}
		return '';
	}
}
