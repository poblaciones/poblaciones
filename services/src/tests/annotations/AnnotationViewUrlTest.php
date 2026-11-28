<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnnotationViewUrl;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la dirección que guarda una vista. No requieren base de datos.
 */
class AnnotationViewUrlTest extends TestCase
{
	public function testAcceptsPathWithFragment() : void
	{
		$url = '/map/12/#/@-34.6,-58.4,12z/l=5!v0!a1';
		$this->assertSame($url, AnnotationViewUrl::Read($url));
	}

	public function testAcceptsTheRootWithFragment() : void
	{
		$this->assertSame('/#/@-34.6,-58.4,12z', AnnotationViewUrl::Read('/#/@-34.6,-58.4,12z'));
	}

	public function testSurroundingSpacesAreTrimmed() : void
	{
		$this->assertSame('/map/12/', AnnotationViewUrl::Read('  /map/12/ '));
	}

	public function testRejectsNonText() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read(['/map/12/']);
	}

	public function testRejectsEmpty() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Debe indicarse la dirección de la vista.');
		AnnotationViewUrl::Read('   ');
	}

	public function testRejectsAbsoluteAddresses() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La dirección de la vista debe ser una ruta del sitio.');
		AnnotationViewUrl::Read('https://otro.example/map/12/');
	}

	public function testRejectsAddressesRelativeToTheProtocol() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read('//otro.example/map/12/');
	}

	public function testRejectsBackslashTrick() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read('/\\otro.example/');
	}

	public function testRejectsScriptSchemes() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read('javascript:alert(1)');
	}

	public function testRejectsControlCharactersAndSpaces() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read("/map/12/\n#x");
	}

	public function testRejectsTooLongAddress() : void
	{
		$this->expectException(PublicException::class);
		AnnotationViewUrl::Read('/' . str_repeat('a', AnnotationViewUrl::MAX_LENGTH));
	}
}
