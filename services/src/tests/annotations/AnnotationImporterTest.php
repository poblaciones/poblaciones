<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationImporter;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la importación de elementos desde GeoJSON, KML y CSV. No requieren base de datos.
 */
class AnnotationImporterTest extends TestCase
{
	private static function geoJson(array $features) : string
	{
		return json_encode(['type' => 'FeatureCollection', 'features' => $features]);
	}

	private static function feature(array $geometry, array $properties) : array
	{
		return ['type' => 'Feature', 'geometry' => $geometry, 'properties' => $properties];
	}

	private static function point(float $lon, float $lat) : array
	{
		return ['type' => 'Point', 'coordinates' => [$lon, $lat]];
	}

	public function testGeoJsonRowsTakeTheTypeOfTheList() : void
	{
		$point = self::geoJson([self::feature(self::point(-58.4, -34.6), ['title' => 'Escuela'])]);
		$line = self::geoJson([self::feature(['type' => 'LineString', 'coordinates' => [[0, 0], [1, 1]]], ['name' => 'Ruta'])]);
		$polygon = self::geoJson([self::feature(['type' => 'Polygon', 'coordinates' => [[[0, 0], [1, 0], [1, 1], [0, 0]]]], ['nombre' => 'Zona'])]);
		$marker = AnnotationImporter::Parse('geojson', $point, 'MARKER');
		$this->assertSame(1, $marker->TotalRows);
		$this->assertSame('MARKER', $marker->Items[0]['Item']->Type);
		$this->assertSame('Escuela', $marker->Items[0]['Item']->Caption);
		$this->assertSame('COMMENT', AnnotationImporter::Parse('geojson', $point, 'COMMENT')->Items[0]['Item']->Type);
		$this->assertSame('LINE', AnnotationImporter::Parse('geojson', $line, 'LINE')->Items[0]['Item']->Type);
		$this->assertSame('POLYGON', AnnotationImporter::Parse('geojson', $polygon, 'POLYGON')->Items[0]['Item']->Type);
	}

	public function testGeoJsonIgnoresATypeDeclaredInTheFile() : void
	{
		$content = self::geoJson([self::feature(self::point(1, 2), ['title' => 'A', 'tipo' => 'comentario', 'type' => 'COMMENT'])]);
		$this->assertSame('MARKER', AnnotationImporter::Parse('geojson', $content, 'MARKER')->Items[0]['Item']->Type);
	}

	public function testGeoJsonReadsDescriptionAndIgnoresColor() : void
	{
		$content = self::geoJson([self::feature(self::point(1, 2), ['title' => 'A', 'description' => 'B', 'color' => '#FF0000'])]);
		$item = AnnotationImporter::Parse('geojson', $content, 'MARKER')->Items[0]['Item'];
		$this->assertSame('B', $item->Description);
		$this->assertNull($item->Color);
	}

	public function testGeoJsonAcceptsASingleFeatureAndABareGeometry() : void
	{
		$single = json_encode(self::feature(self::point(1, 2), ['title' => 'A']));
		$this->assertCount(1, AnnotationImporter::Parse('geojson', $single, 'MARKER')->Items);
		$bare = json_encode(self::point(1, 2));
		$result = AnnotationImporter::Parse('geojson', $bare, 'MARKER');
		$this->assertCount(0, $result->Items);
		$this->assertSame('Debe indicarse el título del elemento.', $result->Errors[0]['Message']);
	}

	public function testGeoJsonMultiGeometryIsReportedNotImported() : void
	{
		$content = self::geoJson([
			self::feature(['type' => 'MultiPoint', 'coordinates' => [[0, 0]]], ['title' => 'A']),
			self::feature(self::point(1, 2), ['title' => 'B'])
		]);
		$result = AnnotationImporter::Parse('geojson', $content, 'MARKER');
		$this->assertCount(1, $result->Items);
		$this->assertSame(2, $result->Items[0]['Row']);
		$this->assertSame(1, $result->Errors[0]['Row']);
		$this->assertSame('El tipo de geometría MultiPoint no está admitido. Se admiten Point, LineString y Polygon.', $result->Errors[0]['Message']);
	}

	public function testGeoJsonRowWithoutTitleIsReportedWithItsNumber() : void
	{
		$content = self::geoJson([self::feature(self::point(1, 2), ['title' => 'A']), self::feature(self::point(3, 4), [])]);
		$result = AnnotationImporter::Parse('geojson', $content, 'MARKER');
		$this->assertCount(1, $result->Items);
		$this->assertSame(2, $result->Errors[0]['Row']);
	}

	public function testGeoJsonOutOfRangeCoordinateIsReported() : void
	{
		$content = self::geoJson([self::feature(self::point(1, 95), ['title' => 'A'])]);
		$result = AnnotationImporter::Parse('geojson', $content, 'MARKER');
		$this->assertSame('Una coordenada de la geometría está fuera de rango.', $result->Errors[0]['Message']);
	}

	public function testRowsWhoseGeometryDoesNotMatchTheListAreReported() : void
	{
		$content = self::geoJson([
			self::feature(self::point(1, 2), ['title' => 'A']),
			self::feature(['type' => 'LineString', 'coordinates' => [[0, 0], [1, 1]]], ['title' => 'B'])
		]);
		$result = AnnotationImporter::Parse('geojson', $content, 'LINE');
		$this->assertCount(1, $result->Items);
		$this->assertSame(2, $result->Items[0]['Row']);
		$this->assertSame(1, $result->Errors[0]['Row']);
		$this->assertSame('El elemento es un punto y la lista admite solo líneas.', $result->Errors[0]['Message']);
	}

	public function testInvalidJsonIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El archivo no es un GeoJSON válido.');
		AnnotationImporter::Parse('geojson', '{no es json', 'MARKER');
	}

	private static function kml(string $placemarks) : string
	{
		return '<?xml version="1.0" encoding="UTF-8"?><kml xmlns="http://www.opengis.net/kml/2.2"><Document>' . $placemarks . '</Document></kml>';
	}

	public function testKmlReadsPointLineAndPolygonIntoListsOfEachType() : void
	{
		$point = self::kml('<Placemark><name>Escuela</name><description>&lt;b&gt;Sin techo&lt;/b&gt;</description><Point><coordinates>-58.4,-34.6,0</coordinates></Point></Placemark>');
		$line = self::kml('<Placemark><name>Ruta</name><LineString><coordinates>0,0,0 1,1,0</coordinates></LineString></Placemark>');
		$polygon = self::kml('<Placemark><name>Zona</name><Polygon><outerBoundaryIs><LinearRing><coordinates>0,0 1,0 1,1 0,0</coordinates></LinearRing></outerBoundaryIs></Polygon></Placemark>');
		$marker = AnnotationImporter::Parse('kml', $point, 'MARKER')->Items[0]['Item'];
		$this->assertSame('MARKER', $marker->Type);
		$this->assertSame('Sin techo', $marker->Description);
		$this->assertSame('POINT(-58.4 -34.6)', $marker->Geometry->ToWkt());
		$this->assertSame('LINE', AnnotationImporter::Parse('kml', $line, 'LINE')->Items[0]['Item']->Type);
		$this->assertSame('POLYGON', AnnotationImporter::Parse('kml', $polygon, 'POLYGON')->Items[0]['Item']->Type);
	}

	public function testKmlPolygonWithHolesAndMultiGeometryAreReported() : void
	{
		$kml = '<kml><Document>'
			. '<Placemark><name>Con hueco</name><Polygon><outerBoundaryIs><LinearRing><coordinates>0,0 9,0 9,9 0,0</coordinates></LinearRing></outerBoundaryIs>'
			. '<innerBoundaryIs><LinearRing><coordinates>1,1 2,1 2,2 1,1</coordinates></LinearRing></innerBoundaryIs></Polygon></Placemark>'
			. '<Placemark><name>Varios</name><MultiGeometry><Point><coordinates>0,0</coordinates></Point></MultiGeometry></Placemark>'
			. '</Document></kml>';
		$result = AnnotationImporter::Parse('kml', $kml, 'POLYGON');
		$this->assertCount(0, $result->Items);
		$this->assertSame('La zona tiene huecos, que no están admitidos.', $result->Errors[0]['Message']);
		$this->assertSame('Las geometrías múltiples no están admitidas.', $result->Errors[1]['Message']);
	}

	public function testKmlWithInvalidCoordinatesIsReported() : void
	{
		$kml = '<kml><Document><Placemark><name>A</name><Point><coordinates>x,y</coordinates></Point></Placemark></Document></kml>';
		$result = AnnotationImporter::Parse('kml', $kml, 'MARKER');
		$this->assertSame('El marcador no tiene coordenadas válidas.', $result->Errors[0]['Message']);
	}

	public function testKmlWithoutPlacemarksIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El archivo no contiene elementos.');
		AnnotationImporter::Parse('kml', '<kml><Document></Document></kml>', 'MARKER');
	}

	public function testMalformedXmlIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El archivo no es un KML válido.');
		AnnotationImporter::Parse('kml', '<kml><Document>', 'MARKER');
	}

	public function testCsvReadsPointsWithCommaDelimiterAndIgnoresColorAndType() : void
	{
		$csv = "titulo,comentario,tipo,lat,lon,color\nEscuela,Sin techo,linea,-34.6,-58.4,#00ff00\nQueja,Ruidos,comentario,-34.7,-58.5,\n";
		$result = AnnotationImporter::Parse('csv', $csv, 'MARKER');
		$this->assertCount(2, $result->Items);
		$this->assertSame('MARKER', $result->Items[0]['Item']->Type);
		$this->assertNull($result->Items[0]['Item']->Color);
		$this->assertSame('MARKER', $result->Items[1]['Item']->Type);
		$this->assertSame(2, $result->Items[0]['Row']);
	}

	public function testCsvRowsTakeTheCommentTypeOfACommentList() : void
	{
		$csv = "Título,Latitud,Longitud\nEscuela,-34.6,-58.4\n";
		$result = AnnotationImporter::Parse('csv', $csv, 'COMMENT');
		$this->assertSame('COMMENT', $result->Items[0]['Item']->Type);
		$this->assertSame('Escuela', $result->Items[0]['Item']->Caption);
	}

	public function testCsvIntoALineListReportsEveryRow() : void
	{
		$result = AnnotationImporter::Parse('csv', "titulo,lat,lon\nA,1,2\n", 'LINE');
		$this->assertCount(0, $result->Items);
		$this->assertSame('El elemento es un punto y la lista admite solo líneas.', $result->Errors[0]['Message']);
	}

	public function testCsvSemicolonDelimiterAllowsDecimalComma() : void
	{
		$csv = "titulo;lat;lon\nEscuela;-34,6;-58,4\n";
		$result = AnnotationImporter::Parse('csv', $csv, 'MARKER');
		$this->assertSame('POINT(-58.4 -34.6)', $result->Items[0]['Item']->Geometry->ToWkt());
	}

	public function testCsvIgnoresBomAndBlankLines() : void
	{
		$csv = "\xEF\xBB\xBFtitulo,lat,lon\n\nEscuela,1,2\n\n";
		$this->assertCount(1, AnnotationImporter::Parse('csv', $csv, 'MARKER')->Items);
	}

	public function testCsvReportsRowsWithNonNumericCoordinates() : void
	{
		$csv = "titulo,lat,lon\nA,x,2\nB,1,2\n";
		$result = AnnotationImporter::Parse('csv', $csv, 'MARKER');
		$this->assertCount(1, $result->Items);
		$this->assertSame(2, $result->Errors[0]['Row']);
		$this->assertSame('La latitud y la longitud deben ser numéricas.', $result->Errors[0]['Message']);
	}

	public function testCsvWithoutCoordinateColumnsIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Faltan las columnas de latitud y longitud.');
		AnnotationImporter::Parse('csv', "titulo,direccion\nA,Calle 1\n", 'MARKER');
	}

	public function testCsvWithoutTitleColumnIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Falta la columna de título.');
		AnnotationImporter::Parse('csv', "lat,lon\n1,2\n", 'MARKER');
	}

	public function testUnknownFormatIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El formato de importación no es válido.');
		AnnotationImporter::Parse('shp', 'x', 'MARKER');
	}

	public function testTooManyRowsIsAnError() : void
	{
		$csv = "titulo,lat,lon\n" . str_repeat("A,1,2\n", AnnotationImporter::MAX_ROWS + 1);
		$this->expectException(PublicException::class);
		AnnotationImporter::Parse('csv', $csv, 'MARKER');
	}

	public function testOversizedContentIsAnError() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El archivo supera el tamaño máximo permitido.');
		AnnotationImporter::Parse('csv', str_repeat('a', AnnotationImporter::MAX_BYTES + 1), 'MARKER');
	}

	public function testPreviewSummarizesTotalsErrorsAndSample() : void
	{
		$content = self::geoJson([
			self::feature(self::point(1, 2), ['title' => 'A']),
			self::feature(self::point(3, 4), [])
		]);
		$preview = AnnotationImporter::Parse('geojson', $content, 'MARKER')->ToPreview();
		$this->assertSame(2, $preview['Total']);
		$this->assertSame(1, $preview['Valid']);
		$this->assertSame(1, $preview['ErrorCount']);
		$this->assertSame([['Row' => 1, 'Caption' => 'A']], $preview['Sample']);
	}
}
