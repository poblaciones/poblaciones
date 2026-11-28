<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationItemData;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la validación de los datos de un elemento enviados por el cliente. No requieren base de datos.
 */
class AnnotationItemDataTest extends TestCase
{
	private const ALL = ['MARKER', 'LINE', 'POLYGON', 'COMMENT', 'VIEW'];

	private static function validData(array $changes = []) : array
	{
		$data = [
			'Type' => 'MARKER',
			'Caption' => 'Escuela sin techo',
			'Description' => 'Visitada en marzo',
			'Color' => '2196F3',
			'Geometry' => ['type' => 'Point', 'coordinates' => [-58.4, -34.6]]
		];
		return array_merge($data, $changes);
	}

	public function testReadsAValidItem() : void
	{
		$item = AnnotationItemData::FromClient(self::validData(), self::ALL);
		$this->assertSame('MARKER', $item->Type);
		$this->assertSame('Escuela sin techo', $item->Caption);
		$this->assertSame('Visitada en marzo', $item->Description);
		$this->assertSame('2196f3', $item->Color);
		$this->assertSame('POINT(-58.4 -34.6)', $item->Geometry->ToWkt());
	}

	public function testCaptionAndDescriptionAreTrimmed() : void
	{
		$item = AnnotationItemData::FromClient(self::validData(['Caption' => '  A  ', 'Description' => ' B ']), self::ALL);
		$this->assertSame('A', $item->Caption);
		$this->assertSame('B', $item->Description);
	}

	public function testDescriptionIsOptional() : void
	{
		$data = self::validData();
		unset($data['Description']);
		$this->assertSame('', AnnotationItemData::FromClient($data, self::ALL)->Description);
	}

	public function testColorIsOptional() : void
	{
		$this->assertNull(AnnotationItemData::FromClient(self::validData(['Color' => '']), self::ALL)->Color);
		$data = self::validData();
		unset($data['Color']);
		$this->assertNull(AnnotationItemData::FromClient($data, self::ALL)->Color);
	}

	public function testRejectsColorWithNumeralOrWrongLength() : void
	{
		$this->expectException(PublicException::class);
		AnnotationItemData::FromClient(self::validData(['Color' => '#2196F3']), self::ALL);
	}

	public function testRejectsNonArrayData() : void
	{
		$this->expectException(PublicException::class);
		AnnotationItemData::FromClient('x', self::ALL);
	}

	public function testRejectsMissingType() : void
	{
		$data = self::validData();
		unset($data['Type']);
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse el tipo de elemento.');
		AnnotationItemData::FromClient($data, self::ALL);
	}

	public function testRejectsTypeNotAllowedByTheDestination() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El destino no admite elementos de este tipo.');
		AnnotationItemData::FromClient(self::validData(), ['COMMENT']);
	}

	public function testRejectsEmptyCaption() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse el título del elemento.');
		AnnotationItemData::FromClient(self::validData(['Caption' => '   ']), self::ALL);
	}

	public function testRejectsTooLongCaption() : void
	{
		$this->expectException(PublicException::class);
		AnnotationItemData::FromClient(self::validData(['Caption' => str_repeat('a', AnnotationItemData::MAX_CAPTION + 1)]), self::ALL);
	}

	public function testAcceptsCaptionAtTheLimitCountingCharactersNotBytes() : void
	{
		$caption = str_repeat('ñ', AnnotationItemData::MAX_CAPTION);
		$item = AnnotationItemData::FromClient(self::validData(['Caption' => $caption]), self::ALL);
		$this->assertSame($caption, $item->Caption);
	}

	public function testRejectsTooLongDescription() : void
	{
		$this->expectException(PublicException::class);
		AnnotationItemData::FromClient(self::validData(['Description' => str_repeat('a', AnnotationItemData::MAX_DESCRIPTION + 1)]), self::ALL);
	}

	public function testRejectsMissingGeometry() : void
	{
		$data = self::validData();
		unset($data['Geometry']);
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse la geometría del elemento.');
		AnnotationItemData::FromClient($data, self::ALL);
	}

	public function testRejectsGeometryOfAnotherType() : void
	{
		$this->expectException(PublicException::class);
		AnnotationItemData::FromClient(self::validData(['Type' => 'LINE']), self::ALL);
	}

	private static function viewData(array $changes = []) : array
	{
		$data = ['Type' => 'VIEW', 'Caption' => 'Vista en Escuelas', 'Description' => '', 'Url' => '/map/12/#/@-34.6,-58.4,12z'];
		return array_merge($data, $changes);
	}

	public function testReadsAViewWithoutGeometry() : void
	{
		$item = AnnotationItemData::FromClient(self::viewData(), self::ALL);
		$this->assertSame('VIEW', $item->Type);
		$this->assertSame('/map/12/#/@-34.6,-58.4,12z', $item->Url);
		$this->assertNull($item->Geometry);
	}

	public function testAViewIgnoresAnyGeometryItReceives() : void
	{
		$item = AnnotationItemData::FromClient(self::viewData(['Geometry' => ['type' => 'Point', 'coordinates' => [-58.4, -34.6]]]), self::ALL);
		$this->assertNull($item->Geometry);
	}

	public function testRejectsAViewWithoutUrl() : void
	{
		$data = self::viewData();
		unset($data['Url']);
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse la dirección de la vista.');
		AnnotationItemData::FromClient($data, self::ALL);
	}

	public function testAShapeItemHasNoUrl() : void
	{
		$item = AnnotationItemData::FromClient(self::validData(['Url' => '/map/12/']), self::ALL);
		$this->assertNull($item->Url);
	}
}
