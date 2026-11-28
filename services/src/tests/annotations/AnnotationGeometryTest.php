<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationGeometry;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de validación y conversión de la geometría de los elementos. No requieren base de datos.
 */
class AnnotationGeometryTest extends TestCase
{
	public function testPointBecomesWktWithLongitudeFirst() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [-58.38, -34.6]], 'MARKER');
		$this->assertSame('POINT(-58.38 -34.6)', $geometry->ToWkt());
	}

	public function testCommentIsStoredAsPoint() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [1, 2]], 'COMMENT');
		$this->assertSame('Point', $geometry->ToGeoJson()['type']);
	}

	public function testLineBecomesWkt() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'LineString', 'coordinates' => [[0, 0], [1, 1], [2, 0]]], 'LINE');
		$this->assertSame('LINESTRING(0 0,1 1,2 0)', $geometry->ToWkt());
	}

	public function testOpenPolygonRingIsClosed() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Polygon', 'coordinates' => [[[0, 0], [1, 0], [1, 1]]]], 'POLYGON');
		$this->assertSame('POLYGON((0 0,1 0,1 1,0 0))', $geometry->ToWkt());
	}

	public function testClosedPolygonRingIsKept() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Polygon', 'coordinates' => [[[0, 0], [1, 0], [1, 1], [0, 0]]]], 'POLYGON');
		$this->assertCount(4, $geometry->ToGeoJson()['coordinates'][0]);
	}

	public function testNumbersAreWrittenWithDotAndWithoutScientificNotation() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [0.00000012, 10.5]], 'MARKER');
		$this->assertSame('POINT(0.00000012 10.5)', $geometry->ToWkt());
	}

	public function testNumericStringsAreAcceptedAsCoordinates() : void
	{
		$geometry = AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => ['-58.5', '-34.5']], 'MARKER');
		$this->assertSame([-58.5, -34.5], $geometry->ToGeoJson()['coordinates']);
	}

	public function testGeoJsonTypeMustMatchTheItemType() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La geometría no corresponde al tipo de elemento.');
		AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [0, 0]], 'LINE');
	}

	public function testRejectsNonArrayGeometry() : void
	{
		$this->expectException(PublicException::class);
		AnnotationGeometry::FromGeoJson('POINT(0 0)', 'MARKER');
	}

	public function testRejectsMissingCoordinates() : void
	{
		$this->expectException(PublicException::class);
		AnnotationGeometry::FromGeoJson(['type' => 'Point'], 'MARKER');
	}

	public function testRejectsOutOfRangeLatitude() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Una coordenada de la geometría está fuera de rango.');
		AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [0, 91]], 'MARKER');
	}

	public function testRejectsOutOfRangeLongitude() : void
	{
		$this->expectException(PublicException::class);
		AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [181, 0]], 'MARKER');
	}

	public function testRejectsNonNumericCoordinates() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Una coordenada de la geometría no es numérica.');
		AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => ['a', 'b']], 'MARKER');
	}

	public function testRejectsLineWithOnePoint() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Una línea requiere al menos dos puntos.');
		AnnotationGeometry::FromGeoJson(['type' => 'LineString', 'coordinates' => [[0, 0]]], 'LINE');
	}

	public function testRejectsPolygonWithTwoPoints() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Una zona requiere al menos tres puntos.');
		AnnotationGeometry::FromGeoJson(['type' => 'Polygon', 'coordinates' => [[[0, 0], [1, 1]]]], 'POLYGON');
	}

	public function testRejectsPolygonWithHoles() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La zona debe tener un único anillo.');
		$ring = [[0, 0], [10, 0], [10, 10], [0, 0]];
		$hole = [[2, 2], [3, 2], [3, 3], [2, 2]];
		AnnotationGeometry::FromGeoJson(['type' => 'Polygon', 'coordinates' => [$ring, $hole]], 'POLYGON');
	}

	public function testRejectsTooManyVertices() : void
	{
		$positions = [];
		for ($n = 0; $n <= AnnotationGeometry::MAX_VERTICES; $n++)
		{
			$positions[] = [0, 0];
		}
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La geometría supera la cantidad máxima de vértices permitida.');
		AnnotationGeometry::FromGeoJson(['type' => 'LineString', 'coordinates' => $positions], 'LINE');
	}

	public function testGeoJsonTypeForRejectsUnknownItemType() : void
	{
		$this->expectException(PublicException::class);
		AnnotationGeometry::GeoJsonTypeFor('CIRCLE');
	}

	public function testGeoJsonTypeForRejectsViews() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Las vistas no tienen geometría.');
		AnnotationGeometry::GeoJsonTypeFor('VIEW');
	}

	public function testOnlyLinesHaveLength() : void
	{
		$point = AnnotationGeometry::FromGeoJson(['type' => 'Point', 'coordinates' => [0, 0]], 'MARKER');
		$this->assertNull($point->LengthMeters());
	}

	public function testOneDegreeOfLatitudeIsAboutOneHundredElevenKilometers() : void
	{
		$line = AnnotationGeometry::FromGeoJson(['type' => 'LineString', 'coordinates' => [[0, 0], [0, 1]]], 'LINE');
		$this->assertEqualsWithDelta(111195.0, $line->LengthMeters(), 100.0);
	}

	public function testLengthIsTheSumOfTheSegments() : void
	{
		$line = AnnotationGeometry::FromGeoJson(['type' => 'LineString', 'coordinates' => [[0, 0], [0, 1], [0, 2]]], 'LINE');
		$this->assertEqualsWithDelta(222390.0, $line->LengthMeters(), 200.0);
	}
}
