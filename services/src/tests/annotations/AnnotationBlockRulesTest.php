<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationBlockRules;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de las reglas de los bloques de un comentario. No requieren base de datos.
 */
class AnnotationBlockRulesTest extends TestCase
{
	public function testReadTextTrimsSurroundingSpaces() : void
	{
		$this->assertSame('Hola', AnnotationBlockRules::ReadText("  Hola \n"));
	}

	public function testReadTextRejectsEmptyText() : void
	{
		$this->expectException(PublicException::class);
		AnnotationBlockRules::ReadText("   ");
	}

	public function testReadTextRejectsNonString() : void
	{
		$this->expectException(PublicException::class);
		AnnotationBlockRules::ReadText(null);
	}

	public function testReadTextRejectsTooLongText() : void
	{
		$this->expectException(PublicException::class);
		AnnotationBlockRules::ReadText(str_repeat('a', AnnotationBlockRules::MAX_TEXT + 1));
	}

	public function testReadTextAcceptsMaximumLength() : void
	{
		$text = str_repeat('a', AnnotationBlockRules::MAX_TEXT);
		$this->assertSame($text, AnnotationBlockRules::ReadText($text));
	}

	public function testOnlyTheAuthorCanEditABlock() : void
	{
		AnnotationBlockRules::CheckCanEdit(true);
		$this->expectException(PublicException::class);
		AnnotationBlockRules::CheckCanEdit(false);
	}

	public function testALastBlockCannotBeRemoved() : void
	{
		$this->expectException(PublicException::class);
		AnnotationBlockRules::CheckCanRemove(1);
	}

	public function testABlockCanBeRemovedWhenOthersRemain() : void
	{
		$this->expectNotToPerformAssertions();
		AnnotationBlockRules::CheckCanRemove(2);
	}
}
