<?php declare(strict_types=1);

namespace helena\tests;

use helena\classes\UserSettingKey;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la validación de claves de preferencias de usuario. No requieren base de datos.
 */
class UserSettingKeyTest extends TestCase
{
	public function testAcceptsLettersDigitsDashAndUnderscore() : void
	{
		$this->assertSame('annotations_last_list-2', UserSettingKey::Check('annotations_last_list-2'));
	}

	public function testRejectsEmptyKey() : void
	{
		$this->expectException(PublicException::class);
		UserSettingKey::Check('');
	}

	public function testRejectsNonString() : void
	{
		$this->expectException(PublicException::class);
		UserSettingKey::Check(null);
	}

	public function testRejectsSpacesAndPunctuation() : void
	{
		$this->expectException(PublicException::class);
		UserSettingKey::Check('mi clave; DROP');
	}

	public function testRejectsKeysLongerThanTheMaximum() : void
	{
		$this->expectException(PublicException::class);
		UserSettingKey::Check(str_repeat('a', UserSettingKey::MAX_LENGTH + 1));
	}
}
