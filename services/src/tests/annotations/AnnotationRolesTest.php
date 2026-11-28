<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationRoles;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de los niveles de acceso a las listas. No requieren base de datos.
 */
class AnnotationRolesTest extends TestCase
{
	public function testViewerCannotEditNorAdminister() : void
	{
		$this->assertTrue(AnnotationRoles::CanView(AnnotationRoles::VIEW));
		$this->assertFalse(AnnotationRoles::CanEdit(AnnotationRoles::VIEW));
		$this->assertFalse(AnnotationRoles::CanAdminister(AnnotationRoles::VIEW));
	}

	public function testEditorCanEditButNotAdminister() : void
	{
		$this->assertTrue(AnnotationRoles::CanEdit(AnnotationRoles::EDIT));
		$this->assertFalse(AnnotationRoles::CanAdminister(AnnotationRoles::EDIT));
	}

	public function testAdministratorCanEditAndAdminister() : void
	{
		$this->assertTrue(AnnotationRoles::CanEdit(AnnotationRoles::ADMIN));
		$this->assertTrue(AnnotationRoles::CanAdminister(AnnotationRoles::ADMIN));
	}

	public function testWithoutRoleNothingIsAllowed() : void
	{
		$this->assertFalse(AnnotationRoles::CanView(null));
		$this->assertFalse(AnnotationRoles::CanEdit(null));
		$this->assertFalse(AnnotationRoles::CanAdminister(null));
	}

	public function testFromClientTranslatesTheViewerVocabulary() : void
	{
		$this->assertSame('V', AnnotationRoles::FromClient('view'));
		$this->assertSame('E', AnnotationRoles::FromClient('edit'));
		$this->assertSame('A', AnnotationRoles::FromClient('admin'));
	}

	public function testFromClientRejectsOwnerAndUnknownValues() : void
	{
		$this->expectException(PublicException::class);
		AnnotationRoles::FromClient('owner');
	}

	public function testFromClientRejectsNonStrings() : void
	{
		$this->expectException(PublicException::class);
		AnnotationRoles::FromClient(null);
	}

	public function testToClientReportsOwnerRegardlessOfStoredRole() : void
	{
		$this->assertSame('owner', AnnotationRoles::ToClient('V', true));
	}

	public function testToClientTranslatesStoredRoles() : void
	{
		$this->assertSame('view', AnnotationRoles::ToClient('V', false));
		$this->assertSame('edit', AnnotationRoles::ToClient('E', false));
		$this->assertSame('admin', AnnotationRoles::ToClient('A', false));
	}

	public function testToClientRejectsUnknownStoredRole() : void
	{
		$this->expectException(PublicException::class);
		AnnotationRoles::ToClient('X', false);
	}

	public function testHighestKeepsTheGreaterLevel() : void
	{
		$this->assertSame('A', AnnotationRoles::Highest('E', 'A'));
		$this->assertSame('A', AnnotationRoles::Highest('A', 'V'));
		$this->assertSame('E', AnnotationRoles::Highest('V', 'E'));
		$this->assertSame('V', AnnotationRoles::Highest('V', 'V'));
	}

	public function testHighestIgnoresMissingRoles() : void
	{
		$this->assertSame('E', AnnotationRoles::Highest(null, 'E'));
		$this->assertNull(AnnotationRoles::Highest(null, null));
	}
}
