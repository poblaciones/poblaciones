<?php

namespace helena\tests\content;

use helena\db\content\VideographyScriptModel;
use helena\services\content\VideographyService;
use helena\services\content\videographies\CoverImages;
use helena\services\studio\StudioVideographyCoverService;
use minga\framework\caching\TwoLevelStringCache;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

class CoverImagesTest extends TestCase
{
	private const HASH = 'a94a8fe5ccb19ba61c4c0873d391e987982fbbd3';
	private const OTHER_HASH = 'b94a8fe5ccb19ba61c4c0873d391e987982fbbd3';

	public function testGuardaUnJpegDeLaMedidaEsperada() : void
	{
		$image = self::Jpeg(CoverImages::WIDTH, CoverImages::HEIGHT);
		$cache = $this->createMock(TwoLevelStringCache::class);
		$cache->expects($this->once())->method('PutData')->with('a', self::HASH, $image);

		(new CoverImages($cache))->Store(self::HASH, $image);
	}

	public function testRechazaLoQueNoEsUnaCaratula() : void
	{
		$cache = $this->createMock(TwoLevelStringCache::class);
		$cache->expects($this->never())->method('PutData');
		$images = new CoverImages($cache);
		$tooBig = self::Jpeg(CoverImages::WIDTH, CoverImages::HEIGHT) . str_repeat('x', CoverImages::MAXIMUM_BYTES);

		foreach (['<script></script>', self::Jpeg(100, 100), $tooBig] as $content)
		{
			try
			{
				$images->Store(self::HASH, $content);
				$this->fail('Se aceptó un contenido que no es una carátula.');
			}
			catch (PublicException $exception)
			{
				$this->addToAssertionCount(1);
			}
		}
	}

	public function testElPedidoDeVariasDevuelveLasGeneradas() : void
	{
		$images = $this->createStub(CoverImages::class);
		$images->method('Find')->willReturnMap([[self::HASH, 'jpeg'], [self::OTHER_HASH, null]]);

		$result = (new VideographyService($images))->GetCoverImages('[' . self::HASH . ',' . self::OTHER_HASH . ']');

		$this->assertSame([self::HASH => 'data:image/jpeg;base64,' . base64_encode('jpeg')], $result['Images']);
		$this->assertFalse($result['IsComplete']);
	}

	public function testElPedidoDeVariasRechazaOtroFormato() : void
	{
		$this->expectException(PublicException::class);
		(new VideographyService($this->createStub(CoverImages::class)))->GetCoverImages('[../secreto]');
	}

	public function testStudioRecibeSoloLasQueFaltan() : void
	{
		$model = $this->createStub(VideographyScriptModel::class);
		$model->method('CurrentCovers')->willReturn([
			['vsc_id' => 4, 'vsc_hash' => self::HASH, 'vsc_cover' => '{"id":"uno"}'],
			['vsc_id' => 9, 'vsc_hash' => self::OTHER_HASH, 'vsc_cover' => '{"id":"dos"}'],
		]);
		$model->method('CountCurrentCovers')->willReturn(2);
		$images = $this->createStub(CoverImages::class);
		$images->method('CanStore')->willReturn(true);
		$images->method('Has')->willReturnMap([[self::HASH, true], [self::OTHER_HASH, false]]);

		$result = (new StudioVideographyCoverService($model, $images))->GetPending(0);

		$this->assertSame([['Id' => 9, 'Hash' => self::OTHER_HASH, 'Cover' => ['id' => 'dos']]], $result['Covers']);
		$this->assertSame(9, $result['AfterId']);
		$this->assertTrue($result['Done']);
	}

	public function testNoGuardaLaDeUnaVideografiaQueCambio() : void
	{
		$model = $this->createStub(VideographyScriptModel::class);
		$model->method('HashOf')->willReturn(self::OTHER_HASH);
		$images = $this->createMock(CoverImages::class);
		$images->expects($this->never())->method('Store');

		$result = (new StudioVideographyCoverService($model, $images))->Store(4, self::HASH, 'jpeg');

		$this->assertFalse($result['Stored']);
	}

	/** Encabezado mínimo de un JPEG, suficiente para leer su medida. */
	private static function Jpeg(int $width, int $height) : string
	{
		return "\xFF\xD8\xFF\xC0" . pack('n', 17) . "\x08" . pack('n', $height) . pack('n', $width)
			. "\x03\x01\x22\x00\x02\x11\x01\x03\x11\x01\xFF\xD9";
	}
}
