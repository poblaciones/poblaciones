<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationExporter;
use helena\classes\annotations\AnnotationImporter;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la exportación de elementos a GeoJSON, KML y CSV. No requieren base de datos.
 */
class AnnotationExporterTest extends TestCase
{
	private const ALL = ['MARKER', 'LINE', 'POLYGON', 'COMMENT'];

	private static function items() : array
	{
		return [
			['Type' => 'MARKER', 'Caption' => 'Escuela "Nº 5"', 'Description' => 'Sin techo, y con ruido & humo',
				'Geometry' => ['type' => 'Point', 'coordinates' => [-58.4, -34.6]]],
			['Type' => 'LINE', 'Caption' => 'Ruta', 'Description' => '',
				'Geometry' => ['type' => 'LineString', 'coordinates' => [[0.0, 0.0], [1.0, 1.0]]]],
			['Type' => 'POLYGON', 'Caption' => 'Zona', 'Description' => 'Inundable',
				'Geometry' => ['type' => 'Polygon', 'coordinates' => [[[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 0.0]]]]],
			['Type' => 'COMMENT', 'Caption' => 'Queja', 'Description' => 'Ruidos',
				'Geometry' => ['type' => 'Point', 'coordinates' => [-58.5, -34.7]]]
		];
	}

	public function testFileNameIsDerivedFromTheListNameWithoutAccentsOrSymbols() : void
	{
		$this->assertSame('Relevamiento_barrio_Sur', AnnotationExporter::SafeFileName('Relevamiento: barrio Sur'));
		$this->assertSame('Observaciones', AnnotationExporter::SafeFileName('Observaciónes'));
		$this->assertSame('anotaciones', AnnotationExporter::SafeFileName('???'));
	}

	public function testGeoJsonKeepsAllTypesAndProperties() : void
	{
		$file = AnnotationExporter::Export('geojson', 'Lista', self::items());
		$this->assertSame('Lista.geojson', $file['FileName']);
		$document = json_decode($file['Content'], true);
		$this->assertSame('FeatureCollection', $document['type']);
		$this->assertCount(4, $document['features']);
		$this->assertFalse(array_key_exists('color', $document['features'][0]['properties']));
		$this->assertSame('Polygon', $document['features'][2]['geometry']['type']);
	}

	private static function itemsOfType(string $type) : array
	{
		return array_values(array_filter(self::items(), function ($item) use ($type) { return $item['Type'] === $type; }));
	}

	public function testGeoJsonDoesNotWriteTheType() : void
	{
		$document = json_decode(AnnotationExporter::Export('geojson', 'Lista', self::items())['Content'], true);
		$this->assertFalse(array_key_exists('type', $document['features'][0]['properties']));
	}

	public function testGeoJsonRoundTripsThroughTheImporter() : void
	{
		$file = AnnotationExporter::Export('geojson', 'Lista', self::itemsOfType('MARKER'));
		$result = AnnotationImporter::Parse('geojson', $file['Content'], 'MARKER');
		$this->assertCount(1, $result->Items);
		$this->assertCount(0, $result->Errors);
		$this->assertSame('Escuela "Nº 5"', $result->Items[0]['Item']->Caption);
	}

	public function testKmlEscapesTextAndRoundTripsGeometry() : void
	{
		$file = AnnotationExporter::Export('kml', 'Lista & más', self::items());
		$this->assertSame('Lista_mas.kml', $file['FileName']);
		$markers = AnnotationImporter::Parse('kml', AnnotationExporter::Export('kml', 'L', self::itemsOfType('MARKER'))['Content'], 'MARKER');
		$this->assertSame('Sin techo, y con ruido & humo', $markers->Items[0]['Item']->Description);
		$lines = AnnotationImporter::Parse('kml', AnnotationExporter::Export('kml', 'L', self::itemsOfType('LINE'))['Content'], 'LINE');
		$this->assertSame('LINESTRING(0 0,1 1)', $lines->Items[0]['Item']->Geometry->ToWkt());
		$polygons = AnnotationImporter::Parse('kml', AnnotationExporter::Export('kml', 'L', self::itemsOfType('POLYGON'))['Content'], 'POLYGON');
		$this->assertSame('POLYGON((0 0,1 0,1 1,0 0))', $polygons->Items[0]['Item']->Geometry->ToWkt());
	}

	public function testCsvWritesOnlyPointsWithoutTypeAndRoundTrips() : void
	{
		$file = AnnotationExporter::Export('csv', 'Lista', self::items());
		$this->assertTrue(strpos($file['Content'], 'tipo') === false);
		$this->assertTrue(strpos($file['Content'], 'color') === false);
		$result = AnnotationImporter::Parse('csv', $file['Content'], 'MARKER');
		$this->assertCount(2, $result->Items);
		$this->assertSame('Sin techo, y con ruido & humo', $result->Items[0]['Item']->Description);
		$this->assertSame('Ruidos', $result->Items[1]['Item']->Description);
	}

	public function testCsvOfAListWithoutPointsIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La lista no tiene marcadores ni comentarios para exportar en CSV.');
		AnnotationExporter::Export('csv', 'Lista', [self::items()[1]]);
	}

	public function testUnknownFormatIsAnError() : void
	{
		$this->expectException(PublicException::class);
		AnnotationExporter::Export('shp', 'Lista', self::items());
	}
}
