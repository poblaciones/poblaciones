<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\AnonymousRateLimit;
use helena\classes\annotations\ReceivedStatus;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de los estados de lo recibido y del límite de envíos sin sesión. No requieren base de datos.
 */
class SmallRulesTest extends TestCase
{
	public function testReceivedStatusesAreNewSeenResolved() : void
	{
		$this->assertSame(['N', 'V', 'R'], ReceivedStatus::All());
	}

	public function testReceivedStatusCheckAcceptsKnownValues() : void
	{
		$this->expectNotToPerformAssertions();
		ReceivedStatus::Check(ReceivedStatus::SEEN);
	}

	public function testReceivedStatusCheckRejectsUnknownValues() : void
	{
		$this->expectException(PublicException::class);
		ReceivedStatus::Check('X');
	}

	public function testRateLimitIsNotExceededBelowTheMaximum() : void
	{
		$this->assertFalse(AnonymousRateLimit::IsExceeded(AnonymousRateLimit::MAX_PER_HOUR - 1));
	}

	public function testRateLimitIsExceededAtTheMaximum() : void
	{
		$this->assertTrue(AnonymousRateLimit::IsExceeded(AnonymousRateLimit::MAX_PER_HOUR));
	}
}
