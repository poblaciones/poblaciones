<?php

namespace helena\tests\content;

use helena\services\content\ContentAccess;
use PHPUnit\Framework\TestCase;

class ContentAccessTest extends TestCase
{
	public static function requests() : array
	{
		return [
			['GET', '/services/content/GetVideos', true],
			['POST', '/services/content/SendContactMessage', true],
			// Una ruta codificada se resuelve igual y no tiene que eludir el control.
			['GET', '/services/%63ontent/GetVideos', true],
			['OPTIONS', '/services/content/GetVideos', false],
			['GET', '/services/content/downloads', false],
			['POST', '/services/content/RegisterUse', false],
			['GET', '/services/metrics/GetSelectedMetric', false],
			['GET', '/map/', false],
		];
	}

	/** @dataProvider requests */
	public function testRequiresPermission(string $method, string $path, bool $expected) : void
	{
		$this->assertSame($expected, ContentAccess::RequiresPermission($method, $path));
	}
}
