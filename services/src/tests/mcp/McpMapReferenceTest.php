<?php

namespace helena\tests\mcp;

use PHPUnit\Framework\TestCase;
use helena\services\mcp\McpMapReference;
use helena\services\mcp\McpToolException;

class McpMapReferenceTest extends TestCase
{
	/**
	 * @dataProvider AcceptedReferences
	 */
	public function testAcceptedReferences(string $reference)
	{
		$this->assertSame(257701, McpMapReference::Parse($reference, '26680'));
	}

	public function AcceptedReferences(): array
	{
		return [
			['257701'],
			[' 257701 '],
			['@257701'],
			['https://poblaciones.org/@257701'],
			['poblaciones.org/@257701/'],
			['https://n2t.net/ark:/26680/257701'],
			['ark:/26680/257701'],
			['https://n2t.net/ark:/26680/257701/8200'],
			['https://mapa.poblaciones.org/map/257701'],
			['https://mapa.poblaciones.org/map/257701/metadata'],
			['https://mapa.poblaciones.org/map/257701/#/l=8200!v0&!r19166'],
			['http://localhost:8000/map/257701#/l=8200']
		];
	}

	/**
	 * @dataProvider RejectedReferences
	 */
	public function testRejectedReferences(string $reference)
	{
		$this->expectException(McpToolException::class);
		McpMapReference::Parse($reference, '26680');
	}

	public function RejectedReferences(): array
	{
		return [
			[''],
			['mortalidad infantil'],
			['25a701'],
			['99999999999999999999'],
			['https://mapa.poblaciones.org/map/'],
			['https://mapa.poblaciones.org/map/#/l=8200'],
			['https://poblaciones.org/users/#/cartographies/2577'],
			['https://ejemplo.org/noticias/257701'],
			['https://n2t.net/ark:/13683/257701'],
			['ver https://poblaciones.org/@257701']
		];
	}

	/**
	 * @dataProvider BoundaryReferences
	 */
	public function testBoundaryReferencesAreExplained(string $reference)
	{
		$this->expectException(McpToolException::class);
		$this->expectExceptionMessage('de una delimitación');
		McpMapReference::Parse($reference, '26680');
	}

	public function BoundaryReferences(): array
	{
		return [['b26'], ['https://poblaciones.org/@b26'], ['https://mapa.poblaciones.org/map/b26'], ['https://n2t.net/ark:/26680/b26']];
	}

	public function testArkIsRejectedWithoutConfiguredNaan()
	{
		$this->expectException(McpToolException::class);
		McpMapReference::Parse('ark:/26680/257701', '');
	}
}
