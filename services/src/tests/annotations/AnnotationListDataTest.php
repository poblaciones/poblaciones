<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationListData;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la validación de los datos de una lista enviados por el cliente. No requieren base de datos.
 */
class AnnotationListDataTest extends TestCase
{
	private static function validData(array $changes = []) : array
	{
		$data = [
			'Name' => 'Relevamiento',
			'Type' => 'LINE',
			'Color' => '#E91E63',
			'WorkId' => 1200,
			'Permissions' => [
				['Identifier' => 'Ana@Example.org', 'Role' => 'edit'],
				['Identifier' => 'beto@example.org', 'Role' => 'view']
			]
		];
		return array_merge($data, $changes);
	}

	public function testReadsAValidList() : void
	{
		$list = AnnotationListData::FromClient(self::validData());
		$this->assertSame('Relevamiento', $list->Name);
		$this->assertSame('LINE', $list->Type);
		$this->assertSame('e91e63', $list->Color);
		$this->assertSame(1200, $list->WorkId);
		$this->assertSame(['ana@example.org' => 'E', 'beto@example.org' => 'V'], $list->Permissions);
	}

	public function testCommentListsKeepTheirColor() : void
	{
		$list = AnnotationListData::FromClient(self::validData(['Type' => 'COMMENT', 'Color' => '#E53935']));
		$this->assertSame('e53935', $list->Color);
	}

	public function testWorkAndPermissionsAreOptional() : void
	{
		$data = self::validData();
		unset($data['WorkId'], $data['Permissions']);
		$list = AnnotationListData::FromClient($data);
		$this->assertNull($list->WorkId);
		$this->assertSame([], $list->Permissions);
	}

	public function testNameIsTrimmed() : void
	{
		$this->assertSame('A', AnnotationListData::FromClient(self::validData(['Name' => '  A ']))->Name);
	}

	public function testRejectsEmptyName() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El nombre de la lista es obligatorio.');
		AnnotationListData::FromClient(self::validData(['Name' => ' ']));
	}

	public function testRejectsTooLongName() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['Name' => str_repeat('a', AnnotationListData::MAX_NAME + 1)]));
	}

	public function testRejectsMissingType() : void
	{
		$data = self::validData();
		unset($data['Type']);
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse el tipo de elemento de la lista.');
		AnnotationListData::FromClient($data);
	}

	public function testRejectsSeveralTypes() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['Type' => ['LINE', 'MARKER']]));
	}

	public function testRejectsUnknownType() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['Type' => 'CIRCLE']));
	}

	public function testColorIsOptional() : void
	{
		$data = self::validData();
		unset($data['Color']);
		$this->assertNull(AnnotationListData::FromClient($data)->Color);
	}

	public function testColorWithoutHashIsAccepted() : void
	{
		$this->assertSame('00acc1', AnnotationListData::FromClient(self::validData(['Color' => '00ACC1']))->Color);
	}

	public function testRejectsInvalidColor() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El color de la lista no es válido.');
		AnnotationListData::FromClient(self::validData(['Color' => 'rojo']));
	}

	public function testRejectsNonPositiveWorkId() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La cartografía base no es válida.');
		AnnotationListData::FromClient(self::validData(['WorkId' => 0]));
	}

	public function testRejectsTextWorkId() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['WorkId' => '12']));
	}

	public function testRejectsInvalidEmail() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El correo ana@ no es válido.');
		AnnotationListData::FromClient(self::validData(['Permissions' => [['Identifier' => 'ana@', 'Role' => 'view']]]));
	}

	public function testRejectsRepeatedPerson() : void
	{
		$permissions = [
			['Identifier' => 'ana@example.org', 'Role' => 'view'],
			['Identifier' => 'ANA@example.org', 'Role' => 'edit']
		];
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La persona ana@example.org figura más de una vez.');
		AnnotationListData::FromClient(self::validData(['Permissions' => $permissions]));
	}

	public function testRejectsPermissionWithoutRole() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['Permissions' => [['Identifier' => 'ana@example.org']]]));
	}

	public function testRejectsOwnerAsAssignableRole() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(self::validData(['Permissions' => [['Identifier' => 'ana@example.org', 'Role' => 'owner']]]));
	}

	public function testRejectsNonArrayData() : void
	{
		$this->expectException(PublicException::class);
		AnnotationListData::FromClient(null);
	}
}
