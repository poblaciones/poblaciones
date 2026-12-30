<?php

namespace helena\tests\content;

use helena\services\content\ContentConfigurationService;
use PHPUnit\Framework\TestCase;

class ContentSignatureTest extends TestCase
{
	public function testCambiaAlSubirCualquierVersionAunqueSeanAltas() : void
	{
		$versions = [40000, 30000, 12000, 5000];
		$signature = ContentConfigurationService::SignatureOf($versions);
		foreach (array_keys($versions) as $position)
		{
			$incremented = $versions;
			$incremented[$position]++;
			$this->assertGreaterThan($signature, ContentConfigurationService::SignatureOf($incremented));
		}
	}
}
