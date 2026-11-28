<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Valida una geometría GeoJSON recibida del cliente y la convierte a WKT para MySQL.
// Las coordenadas son [longitud, latitud], igual que el resto de las geometrías del sitio.
class AnnotationGeometry
{
	public const MAX_VERTICES = 5000;

	private array $geometry;

	private function __construct(array $geometry)
	{
		$this->geometry = $geometry;
	}

	public static function FromGeoJson($geometry, string $itemType): AnnotationGeometry
	{
		if (is_array($geometry) == false || isset($geometry['type']) == false || isset($geometry['coordinates']) == false)
			throw new PublicException('La geometría del elemento no es válida.');
		if (is_array($geometry['coordinates']) == false)
			throw new PublicException('La geometría del elemento no es válida.');
		$expected = self::GeoJsonTypeFor($itemType);
		if ($geometry['type'] !== $expected)
			throw new PublicException('La geometría no corresponde al tipo de elemento.');
		$normalized = ['type' => $expected];
		if ($expected === 'Point')
			$normalized['coordinates'] = self::ReadPosition($geometry['coordinates']);
		if ($expected === 'LineString')
			$normalized['coordinates'] = self::ReadLine($geometry['coordinates']);
		if ($expected === 'Polygon')
			$normalized['coordinates'] = self::ReadPolygon($geometry['coordinates']);
		return new AnnotationGeometry($normalized);
	}

	public static function GeoJsonTypeFor(string $itemType): string
	{
		AnnotationTypes::Check($itemType);
		if (AnnotationTypes::HasGeometry($itemType) == false)
			throw new PublicException('Las vistas no tienen geometría.');
		if ($itemType === AnnotationTypes::LINE)
			return 'LineString';
		if ($itemType === AnnotationTypes::POLYGON)
			return 'Polygon';
		return 'Point';
	}

	private const GEOJSON_NAMES = ['Point' => 'un punto', 'LineString' => 'una línea', 'Polygon' => 'una zona'];
	private const TYPE_NAMES = ['MARKER' => 'marcadores', 'COMMENT' => 'comentarios', 'LINE' => 'líneas', 'POLYGON' => 'zonas', 'VIEW' => 'vistas'];

	// Mensaje por fila al importar: el archivo trae una geometría que la lista destino no admite.
	public static function CheckMatchesType(string $geoJsonType, string $itemType): void
	{
		if (self::GeoJsonTypeFor($itemType) !== $geoJsonType)
			throw new PublicException('El elemento es ' . self::GEOJSON_NAMES[$geoJsonType] . ' y la lista admite solo ' . self::TYPE_NAMES[$itemType] . '.');
	}

	public function ToGeoJson(): array
	{
		return $this->geometry;
	}

	// Solo las líneas tienen largo. La superficie de un polígono la calcula la base (GeometryAreaSphere).
	public function LengthMeters(): ?float
	{
		if ($this->geometry['type'] !== 'LineString')
			return null;
		$positions = $this->geometry['coordinates'];
		$total = 0.0;
		for ($n = 1; $n < count($positions); $n++)
		{
			$total += self::HaversineMeters($positions[$n - 1], $positions[$n]);
		}
		return $total;
	}

	public function ToWkt(): string
	{
		$coordinates = $this->geometry['coordinates'];
		if ($this->geometry['type'] === 'Point')
			return 'POINT(' . self::PositionText($coordinates) . ')';
		if ($this->geometry['type'] === 'LineString')
			return 'LINESTRING(' . self::LineText($coordinates) . ')';
		return 'POLYGON((' . self::LineText($coordinates[0]) . '))';
	}

	private static function HaversineMeters(array $from, array $to): float
	{
		$earthRadius = 6371008.8;
		$latitudeFrom = deg2rad($from[1]);
		$latitudeTo = deg2rad($to[1]);
		$deltaLatitude = $latitudeTo - $latitudeFrom;
		$deltaLongitude = deg2rad($to[0] - $from[0]);
		$a = sin($deltaLatitude / 2) ** 2 + cos($latitudeFrom) * cos($latitudeTo) * sin($deltaLongitude / 2) ** 2;
		return 2 * $earthRadius * asin(min(1.0, sqrt($a)));
	}

	private static function ReadPosition($position): array
	{
		if (is_array($position) == false || count($position) < 2)
			throw new PublicException('Una coordenada de la geometría no es válida.');
		$longitude = $position[0];
		$latitude = $position[1];
		if (is_numeric($longitude) == false || is_numeric($latitude) == false)
			throw new PublicException('Una coordenada de la geometría no es numérica.');
		$longitude = floatval($longitude);
		$latitude = floatval($latitude);
		if ($longitude < -180 || $longitude > 180 || $latitude < -90 || $latitude > 90)
			throw new PublicException('Una coordenada de la geometría está fuera de rango.');
		return [$longitude, $latitude];
	}

	private static function ReadLine(array $positions): array
	{
		if (count($positions) < 2)
			throw new PublicException('Una línea requiere al menos dos puntos.');
		return self::ReadPositions($positions);
	}

	private static function ReadPositions(array $positions): array
	{
		if (count($positions) > self::MAX_VERTICES)
			throw new PublicException('La geometría supera la cantidad máxima de vértices permitida.');
		$read = [];
		foreach ($positions as $position)
		{
			$read[] = self::ReadPosition($position);
		}
		return $read;
	}

	// Se admite un solo anillo: los elementos no tienen huecos. Si el anillo llega abierto se cierra.
	private static function ReadPolygon(array $rings): array
	{
		if (count($rings) != 1)
			throw new PublicException('La zona debe tener un único anillo.');
		$ring = self::ReadPositions($rings[0]);
		$last = count($ring) - 1;
		if ($ring[0] != $ring[$last])
		{
			$ring[] = $ring[0];
		}
		if (count($ring) < 4)
			throw new PublicException('Una zona requiere al menos tres puntos.');
		return [$ring];
	}

	private static function PositionText(array $position): string
	{
		return self::Number($position[0]) . ' ' . self::Number($position[1]);
	}

	private static function LineText(array $positions): string
	{
		$texts = [];
		foreach ($positions as $position)
		{
			$texts[] = self::PositionText($position);
		}
		return implode(',', $texts);
	}

	// Sin notación científica ni separador decimal local: MySQL exige punto.
	private static function Number(float $value): string
	{
		return rtrim(rtrim(number_format($value, 9, '.', ''), '0'), '.');
	}
}
