<?php

namespace helena\db\annotations;

use helena\classes\annotations\AnnotationGeometry;

// Fragmentos SQL comunes a las dos tablas de elementos (annotation_item y received_item).
// $prefix es el prefijo de columnas de la tabla: 'ani' o 'rci'.
class ItemGeometrySql
{
	public static function SelectColumns(string $prefix): string
	{
		return "ST_AsGeoJSON(" . $prefix . "_geometry) AS Geometry,
				ST_Y(" . $prefix . "_centroid) AS Lat, ST_X(" . $prefix . "_centroid) AS Lon,
				" . $prefix . "_length_m AS LengthMeters, " . $prefix . "_area_m2 AS AreaSquareMeters";
	}

	// Valores de las columnas geometría, centroide, largo y superficie (en ese orden).
	// El largo se calcula en PHP; la superficie, en la base, y solo para polígonos.
	public static function InsertValues(?AnnotationGeometry $geometry): string
	{
		if ($geometry === null)
			return "NULL, NULL, NULL, NULL";
		return "ST_GeomFromText(?), GeometryCentroid(ST_GeomFromText(?)), ?, " . self::AreaValue($geometry);
	}

	// Mismos parámetros y orden que InsertValues.
	public static function UpdateAssignments(string $prefix, ?AnnotationGeometry $geometry): string
	{
		if ($geometry === null)
			return $prefix . "_geometry = NULL, " . $prefix . "_centroid = NULL, " . $prefix . "_length_m = NULL, " . $prefix . "_area_m2 = NULL";
		return $prefix . "_geometry = ST_GeomFromText(?), " . $prefix . "_centroid = GeometryCentroid(ST_GeomFromText(?)), "
			. $prefix . "_length_m = ?, " . $prefix . "_area_m2 = " . self::AreaValue($geometry);
	}

	private static function AreaValue(AnnotationGeometry $geometry): string
	{
		if ($geometry->ToGeoJson()['type'] === 'Polygon')
			return 'GeometryAreaSphere(ST_GeomFromText(?))';
		return 'NULL';
	}

	public static function InsertParams(?AnnotationGeometry $geometry): array
	{
		if ($geometry === null)
			return [];
		$wkt = $geometry->ToWkt();
		$params = [$wkt, $wkt, $geometry->LengthMeters()];
		if ($geometry->ToGeoJson()['type'] === 'Polygon')
			$params[] = $wkt;
		return $params;
	}

	// Convierte las filas leídas con SelectColumns al formato de respuesta (Geometry como objeto GeoJSON).
	// Una vista no tiene geometría: sus columnas son nulas.
	public static function Decode(array $row): array
	{
		if ($row['Geometry'] === null)
			return $row;
		$row['Geometry'] = json_decode($row['Geometry'], true);
		$row['Lat'] = floatval($row['Lat']);
		$row['Lon'] = floatval($row['Lon']);
		return $row;
	}
}
