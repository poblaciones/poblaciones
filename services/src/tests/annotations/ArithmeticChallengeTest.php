<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\ArithmeticChallenge;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la verificación aritmética del envío de comentarios sin sesión. No requieren base de datos.
 */
class ArithmeticChallengeTest extends TestCase
{
	public function testQuestionShowsBothOperands() : void
	{
		$this->assertSame('¿Cuánto es 3 + 4?', (new ArithmeticChallenge(3, 4))->Question());
	}

	public function testAcceptsTheCorrectSumAsIntegerOrText() : void
	{
		$challenge = new ArithmeticChallenge(3, 4);
		$this->assertTrue($challenge->Accepts(7));
		$this->assertTrue($challenge->Accepts('7'));
		$this->assertTrue($challenge->Accepts(' 7 '));
	}

	public function testRejectsWrongSums() : void
	{
		$challenge = new ArithmeticChallenge(3, 4);
		$this->assertFalse($challenge->Accepts(8));
		$this->assertFalse($challenge->Accepts('12'));
	}

	public function testRejectsAnswersThatAreNotPlainNumbers() : void
	{
		$challenge = new ArithmeticChallenge(3, 4);
		$this->assertFalse($challenge->Accepts('7abc'));
		$this->assertFalse($challenge->Accepts('7.0'));
		$this->assertFalse($challenge->Accepts(''));
		$this->assertFalse($challenge->Accepts(null));
		$this->assertFalse($challenge->Accepts([7]));
	}

	public function testStoredFormRoundTrips() : void
	{
		$restored = ArithmeticChallenge::FromArray((new ArithmeticChallenge(5, 6))->ToArray());
		$this->assertNotNull($restored);
		$this->assertTrue($restored->Accepts(11));
	}

	public function testFromArrayReturnsNullForIncompleteData() : void
	{
		$this->assertNull(ArithmeticChallenge::FromArray(null));
		$this->assertNull(ArithmeticChallenge::FromArray(['left' => 1]));
		$this->assertNull(ArithmeticChallenge::FromArray('7'));
	}

	public function testRandomChallengeUsesSmallOperandsAndAcceptsItsOwnSum() : void
	{
		for ($n = 0; $n < 50; $n++)
		{
			$stored = ArithmeticChallenge::Random()->ToArray();
			$this->assertGreaterThanOrEqual(2, $stored['left']);
			$this->assertLessThanOrEqual(9, $stored['left']);
			$this->assertGreaterThanOrEqual(2, $stored['right']);
			$this->assertLessThanOrEqual(9, $stored['right']);
			$this->assertTrue(ArithmeticChallenge::FromArray($stored)->Accepts($stored['left'] + $stored['right']));
		}
	}
}
