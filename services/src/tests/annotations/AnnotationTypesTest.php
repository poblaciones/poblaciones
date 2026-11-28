<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationTypes;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas del vocabulario de tipos de elementos. No requieren base de datos.
 */
class AnnotationTypesTest extends TestCase
{
	public function testAllListsTheFiveTypesInCanonicalOrder() : void
	{
		$this->assertSame(['MARKER', 'LINE', 'POLYGON', 'COMMENT', 'VIEW'], AnnotationTypes::All());
	}

	public function testOnlyViewsHaveNoGeometry() : void
	{
		$this->assertFalse(AnnotationTypes::HasGeometry('VIEW'));
		$this->assertTrue(AnnotationTypes::HasGeometry('MARKER'));
		$this->assertTrue(AnnotationTypes::HasGeometry('COMMENT'));
	}

	public function testViewsCannotBeReceived() : void
	{
		$this->assertSame(['MARKER', 'LINE', 'POLYGON', 'COMMENT'], AnnotationTypes::Receivable());
	}

	public function testIsValidAcceptsKnownTypesOnly() : void
	{
		$this->assertTrue(AnnotationTypes::IsValid('LINE'));
		$this->assertFalse(AnnotationTypes::IsValid('CIRCLE'));
		$this->assertFalse(AnnotationTypes::IsValid('line'));
	}

	public function testCheckRejectsUnknownType() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('El tipo de elemento no es válido.');
		AnnotationTypes::Check('CIRCLE');
	}

	public function testSerializeUsesCanonicalOrderWhateverTheInputOrder() : void
	{
		$this->assertSame('MARKER,POLYGON,COMMENT', AnnotationTypes::Serialize(['COMMENT', 'POLYGON', 'MARKER']));
	}

	public function testSerializeDropsRepeatedTypes() : void
	{
		$this->assertSame('LINE', AnnotationTypes::Serialize(['LINE', 'LINE']));
	}

	public function testParseOfEmptyTextIsEmptyList() : void
	{
		$this->assertSame([], AnnotationTypes::Parse(''));
	}

	public function testParseRoundTripsSerialize() : void
	{
		$types = ['MARKER', 'LINE'];
		$this->assertSame($types, AnnotationTypes::Parse(AnnotationTypes::Serialize($types)));
	}

	public function testParseRejectsCorruptStoredValue() : void
	{
		$this->expectException(PublicException::class);
		AnnotationTypes::Parse('MARKER,XX');
	}

	public function testNormalizeSortsAndRemovesDuplicates() : void
	{
		$this->assertSame(['MARKER', 'COMMENT'], AnnotationTypes::Normalize(['COMMENT', 'MARKER', 'COMMENT']));
	}

	public function testNormalizeRejectsNonStringEntries() : void
	{
		$this->expectException(PublicException::class);
		AnnotationTypes::Normalize([1]);
	}

	public function testNormalizeRejectsUnknownEntries() : void
	{
		$this->expectException(PublicException::class);
		AnnotationTypes::Normalize(['MARKER', 'CIRCLE']);
	}
}
