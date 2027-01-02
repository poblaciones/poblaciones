<?php

namespace helena\tests\content;

use helena\db\content\VideographyScriptModel;
use minga\framework\Context;
use minga\framework\IO;
use minga\framework\settings\CacheSettings;
use helena\services\content\VideographyService;
use helena\services\content\videographies\CoverImages;
use helena\services\studio\StudioVideographyCoverService;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

class CoverImagesTest extends TestCase
{
	private const HASH = 'a94a8fe5ccb19ba61c4c0873d391e987982fbbd3';
	private const OTHER_HASH = 'b94a8fe5ccb19ba61c4c0873d391e987982fbbd3';

	private string $folder;
	private CacheSettings $cacheSettings;
	private $storagePath;

	protected function setUp() : void
	{
		$this->folder = sys_get_temp_dir() . '/caratulas_' . uniqid();
		$this->storagePath = Context::Settings()->storagePath;
		$this->cacheSettings = clone Context::Settings()->Cache();
		Context::Settings()->storagePath = $this->folder;
		Context::Settings()->Cache()->Enabled = CacheSettings::DisabledWrite;
	}

	protected function tearDown() : void
	{
		Context::Settings()->Cache()->Enabled = $this->cacheSettings->Enabled;
		Context::Settings()->Cache()->FileSystemMode = $this->cacheSettings->FileSystemMode;
		Context::Settings()->storagePath = $this->storagePath;
		if (is_dir($this->folder))
			IO::RemoveDirectory($this->folder);
	}

	public static function StorageModes() : array
	{
		return ['archivos' => [CacheSettings::FILE], 'SQLite' => [CacheSettings::SQLITE3]];
	}

	private function Images(int $mode = CacheSettings::SQLITE3) : CoverImages
	{
		Context::Settings()->Cache()->FileSystemMode = $mode;
		return new CoverImages();
	}

	/** @dataProvider StorageModes */
	public function testGuardaYLeeAunqueLaCacheEsteParaEscribirSiempre(int $mode) : void
	{
		$image = self::Jpeg(CoverImages::WIDTH, CoverImages::HEIGHT);
		$images = $this->Images($mode);

		$images->Store(self::HASH, $image);

		$this->assertTrue($images->CanStore());
		$this->assertSame($image, $images->Find(self::HASH));
		$this->assertNull($images->Find(self::OTHER_HASH));
	}

	/** @dataProvider StorageModes */
	public function testRehacerTodasBorraLasGuardadas(int $mode) : void
	{
		$images = $this->Images($mode);
		$images->Store(self::HASH, self::Jpeg(CoverImages::WIDTH, CoverImages::HEIGHT));

		$images->Clear();

		$this->assertFalse($images->Has(self::HASH));
	}

	public function testRechazaLoQueNoEsUnaCaratula() : void
	{
		$images = $this->Images();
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
		$this->assertFalse($images->Has(self::HASH));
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

	public function testStudioListaLasGuardadasConSuLugar() : void
	{
		$cover = '{"volanta":"Vivienda","lugar":{"nombre":"Tandil","contexto":"Partido, Buenos Aires"}}';
		$model = $this->createStub(VideographyScriptModel::class);
		$model->method('CurrentCovers')->willReturn([
			['vsc_id' => 4, 'vsc_hash' => self::HASH, 'vsc_cover' => $cover, 'ItemId' => 77],
			['vsc_id' => 9, 'vsc_hash' => self::OTHER_HASH, 'vsc_cover' => $cover, 'ItemId' => 78],
		]);
		$images = $this->createStub(CoverImages::class);
		$images->method('Find')->willReturnMap([[self::HASH, 'jpeg'], [self::OTHER_HASH, null]]);

		$result = (new StudioVideographyCoverService($model, $images))->GetStored(0);

		$this->assertSame([['Id' => 4, 'PlaceId' => 77, 'Place' => 'Tandil', 'Context' => 'Partido, Buenos Aires',
			'Title' => 'Vivienda', 'Image' => 'data:image/jpeg;base64,' . base64_encode('jpeg')]], $result['Covers']);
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
