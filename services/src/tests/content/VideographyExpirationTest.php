<?php

namespace helena\tests\content;

use helena\db\content\VideographyScriptModel;
use helena\services\content\videographies\PublishedPlaces;
use helena\services\content\videographies\VideographyStore;
use PHPUnit\Framework\TestCase;

class VideographyExpirationTest extends TestCase
{
	private const CURRENT_VERSION = 8;

	public function testUnaGuardadaAlDiaSeDevuelveSinComponer() : void
	{
		$model = $this->ModelWithStored(self::CURRENT_VERSION);
		$store = $this->Store($model, null);
		$store->expects($this->never())->method('Compose');

		$this->assertSame('Población', $store->Get(100, 'poblacion')['titulo']);
		$this->assertSame([], $model->saved);
	}

	public function testUnaVencidaSinCambiosSoloSeMarcaAlDia() : void
	{
		$model = $this->ModelWithStored(self::CURRENT_VERSION - 1);
		$store = $this->Store($model, self::Script('Población'));

		$this->assertSame('Población', $store->Get(100, 'poblacion')['titulo']);
		$this->assertSame([[1, self::CURRENT_VERSION]], $model->marked);
		$this->assertSame([], $model->saved);
	}

	public function testUnaVencidaConCambiosSeGuardaDeNuevo() : void
	{
		$model = $this->ModelWithStored(self::CURRENT_VERSION - 1);
		$store = $this->Store($model, self::Script('Población nueva'));

		$this->assertSame('Población nueva', $store->Get(100, 'poblacion')['titulo']);
		$this->assertSame(self::CURRENT_VERSION, $model->saved[0]['dataVersion']);
	}

	public function testUnaVencidaSinDatosSeRetira() : void
	{
		$model = $this->ModelWithStored(self::CURRENT_VERSION - 1);
		$store = $this->Store($model, null);

		$this->assertNull($store->Get(100, 'poblacion'));
		$this->assertSame([1], $model->deleted);
	}

	private function Store(VideographyScriptModel $model, ?array $composed)
	{
		$places = $this->createStub(PublishedPlaces::class);
		$places->method('PlaceId')->willReturn(10);
		$store = $this->getMockBuilder(VideographyStore::class)->setConstructorArgs([$model])
			->onlyMethods(['Places', 'Compose'])->getMock();
		$store->method('Places')->willReturn($places);
		$store->method('Compose')->willReturn($composed);
		return $store;
	}

	private function ModelWithStored(int $dataVersion) : VideographyScriptModel
	{
		$script = self::Script('Población');
		$row = ['vsc_id' => 1, 'vsc_place_id' => 10, 'vsc_videography_topic_id' => 3, 'vsc_data_version' => $dataVersion,
			'vsc_script' => gzencode(VideographyStore::Json($script)), 'vsc_hash' => VideographyStore::Hash($script),
			'vsc_choices' => '{"elecciones":[],"vuelta":0}'];
		return new class($row, self::CURRENT_VERSION) extends VideographyScriptModel
		{
			public array $saved = [];
			public array $marked = [];
			public array $deleted = [];

			public function __construct(private array $row, private int $currentVersion)
			{
			}

			public function Find(int $placeId, int $topicId) : ?array
			{
				return $this->row;
			}

			public function TopicId(string $key) : ?int
			{
				return 3;
			}

			public function CurrentDataVersion() : int
			{
				return $this->currentVersion;
			}

			public function DataDate() : string
			{
				return '2026-12-30';
			}

			public function Save(int $placeId, int $topicId, array $values) : void
			{
				$this->saved[] = $values;
			}

			public function MarkCurrent(int $id, int $dataVersion) : void
			{
				$this->marked[] = [$id, $dataVersion];
			}

			public function Delete(int $id) : void
			{
				$this->deleted[] = $id;
			}
		};
	}

	private static function Script(string $title) : array
	{
		return ['id' => 'x', 'tema' => 'poblacion', 'portada' => 'contorno', 'estilo' => [], 'volanta' => '', 'titulo' => $title,
			'lugar' => [], 'mapa' => ['provincias' => [], 'anillos' => [], 'centro' => [], 'vecinos' => [], 'marco' => null],
			'escenas' => [], 'elecciones' => [], 'vuelta' => 0];
	}
}
