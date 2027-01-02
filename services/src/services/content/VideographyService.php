<?php

namespace helena\services\content;

use helena\db\content\VideographyPlaceModel;
use helena\services\common\BaseService;
use helena\services\content\videographies\CoverImages;
use helena\services\content\videographies\VideographyStore;
use helena\services\content\videographies\VoiceLibrary;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Videografías para el sitio. Se componen la primera vez que se piden y quedan guardadas. */
class VideographyService extends BaseService
{
	public const MAXIMUM_COVERS = 40;
	private const LARGEST_PER_LEVEL = 12;
	private const SECONDS_TO_COMPOSE = 300;

	private VideographyStore $store;
	private CoverImages $images;

	public function __construct(?CoverImages $images = null)
	{
		if ($images === null)
			$images = new CoverImages();
		$this->store = new VideographyStore();
		$this->images = $images;
	}

	/** El guion, con su huella. Nulo si no hay datos para componerlo: el sitio muestra la ficha del lugar. */
	public function GetScript(int $itemId, string $topic) : array
	{
		Profiling::BeginTimer();
		$result = ['Script' => $this->store->Get($itemId, $topic),
			'VoiceIndexVersion' => (new VoiceLibrary())->IndexVersion()];
		Profiling::EndTimer();
		return $result;
	}

	/** Las videografías disponibles de un lugar, con sus portadas. */
	public function GetPlaceVideographies(int $itemId) : array
	{
		Profiling::BeginTimer();
		// La primera composición de un lugar grande puede superar el límite por defecto de PHP; después queda guardada.
		set_time_limit(self::SECONDS_TO_COMPOSE);
		$topics = [];
		foreach ($this->store->TopicsFor($itemId) as $topic)
		{
			$cover = $this->CoverOf($itemId, $topic);
			if ($cover !== null)
				$topics[] = $cover;
		}
		$result = ['Videographies' => $topics];
		Profiling::EndTimer();
		return $result;
	}

	/** $requests: lista de «lugar:tema» separados por coma.
	 *  $withDrawing pide los datos para dibujarlas aunque tengan imagen. */
	public function GetCovers(string $requests, bool $withDrawing = false) : array
	{
		Profiling::BeginTimer();
		$pairs = explode(',', $requests);
		if (count($pairs) > self::MAXIMUM_COVERS)
			throw new PublicException('Se pidieron demasiadas portadas.');
		$covers = [];
		foreach ($pairs as $pair)
		{
			if (preg_match('/^(\d+):(\w+)$/', $pair, $parts) !== 1)
				throw new PublicException('El pedido de portadas no es válido.');
			$cover = $this->CoverOf(intval($parts[1]), $parts[2], $withDrawing);
			if ($cover !== null)
				$covers[] = $cover;
		}
		$result = ['Covers' => $covers];
		Profiling::EndTimer();
		return $result;
	}

	/** $items: huellas separadas por coma, entre corchetes. Devuelve las imágenes que ya se generaron. */
	public function GetCoverImages(string $items) : array
	{
		Profiling::BeginTimer();
		if (preg_match('/^\[([0-9a-f]{40}(,[0-9a-f]{40})*)\]$/D', $items, $parts) !== 1)
			throw new PublicException('El pedido de carátulas no es válido.');
		$hashes = explode(',', $parts[1]);
		if (count($hashes) > self::MAXIMUM_COVERS)
			throw new PublicException('Se pidieron demasiadas carátulas.');
		$images = [];
		foreach ($hashes as $hash)
		{
			$image = $this->images->Find($hash);
			if ($image !== null)
				$images[$hash] = 'data:image/jpeg;base64,' . base64_encode($image);
		}
		$result = ['Images' => $images, 'IsComplete' => count($images) === count($hashes)];
		Profiling::EndTimer();
		return $result;
	}

	/** La selección de la portada del sitio: cambia cada día y no repite lugar ni tema seguidos. */
	public function GetDailyCovers(string $day) : array
	{
		Profiling::BeginTimer();
		$model = new VideographyPlaceModel();
		$covers = [];
		$usedTopics = [];
		foreach ($model->LevelIds() as $levelId)
		{
			$largest = $model->LargestItems($levelId, self::LARGEST_PER_LEVEL);
			$itemIds = self::Rotated($largest, $day . '/' . $levelId);
			$cover = $this->FirstCover($itemIds, $usedTopics);
			if ($cover !== null)
			{
				$covers[] = $cover;
				$usedTopics[$cover['Topic']] = true;
			}
		}
		$result = ['Covers' => $covers];
		Profiling::EndTimer();
		return $result;
	}

	/** Videografías de los lugares dados, cada una de un tema distinto mientras se pueda. */
	public function CoversOfPlaces(array $itemIds, int $limit) : array
	{
		Profiling::BeginTimer();
		$covers = [];
		$usedTopics = [];
		foreach ($itemIds as $itemId)
		{
			if (count($covers) < $limit)
			{
				$cover = $this->FirstCover([$itemId], $usedTopics);
				if ($cover !== null)
				{
					$covers[] = $cover;
					$usedTopics[$cover['Topic']] = true;
				}
			}
		}
		Profiling::EndTimer();
		return $covers;
	}

	/** El tema dado en alguna de las provincias, elegida según la clave. Nulo si no se puede componer. */
	public function CoverOfTopic(string $topic, string $key) : ?array
	{
		Profiling::BeginTimer();
		$model = new VideographyPlaceModel();
		$levelIds = $model->LevelIds();
		if (count($levelIds) === 0)
		{
			Profiling::EndTimer();
			return null;
		}
		foreach (self::Rotated($model->LargestItems($levelIds[0], self::LARGEST_PER_LEVEL), $key) as $itemId)
		{
			$cover = $this->CoverOf($itemId, $topic);
			if ($cover !== null)
			{
				Profiling::EndTimer();
				return $cover;
			}
		}
		Profiling::EndTimer();
		return null;
	}

	private function FirstCover(array $itemIds, array $usedTopics) : ?array
	{
		Profiling::BeginTimer();
		foreach ($itemIds as $itemId)
		{
			$topics = $this->store->TopicsFor($itemId);
			$preferred = array_values(array_filter($topics, fn ($topic) => !isset($usedTopics[$topic])));
			if (count($preferred) === 0)
				$preferred = $topics;
			if (count($preferred) > 0)
			{
				$result = $this->CoverOf($itemId, self::Rotated($preferred, (string) $itemId)[0]);
				Profiling::EndTimer();
				return $result;
			}
		}
		Profiling::EndTimer();
		return null;
	}

	/** Orden estable que depende de la clave. */
	private static function Rotated(array $values, string $key) : array
	{
		usort($values, fn ($one, $other) => sha1($key . '/' . $one) <=> sha1($key . '/' . $other));
		return $values;
	}

	private function CoverOf(int $itemId, string $topic, bool $withDrawing = false) : ?array
	{
		Profiling::BeginTimer();
		$script = $this->store->Get($itemId, $topic);
		if ($script === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$definition = $this->store->Definitions()->sintesis[$topic];
		$result = array_merge(VideographyStore::Cover($script), ['Topic' => $topic, 'Caption' => $definition['nombre'],
			'Icon' => $definition['icono'], 'IsGeneral' => $definition['presentacion'], 'PlaceId' => $itemId, 'Hash' => $script['huella']]);
		$result['HasImage'] = !$withDrawing && $this->images->Has($script['huella']);
		if ($result['HasImage'])
		{
			// Con la imagen no hace falta enviar la geometría ni la escena.
			unset($result['mapa'], $result['escena']);
		}
		Profiling::EndTimer();
		return $result;
	}

	public function GetVoiceCatalog() : array
	{
		Profiling::BeginTimer();
		$result = (new VoiceLibrary())->Catalog();
		Profiling::EndTimer();
		return $result;
	}
}
