<?php

namespace helena\services\content\videographies;

use helena\db\content\VideographyScriptModel;
use minga\framework\Profiling;

/** Compone y guarda videografías. Las guardadas conservan sus elecciones hasta que se pide rehacerlas.
 *  Las vencidas se vuelven a componer al pedirlas. */
class VideographyStore
{
	/** Un lugar dentro del cual se componen varias videografías comparte la lectura de sus datos. */
	private ?Definitions $definitions = null;
	private ?PublishedPlaces $places = null;
	private ?Composer $composer = null;
	private VideographyScriptModel $model;

	private ?int $dataVersion = null;

	public function __construct(?VideographyScriptModel $model = null)
	{
		if ($model === null)
			$model = new VideographyScriptModel();
		$this->model = $model;
	}

	private function DataVersion() : int
	{
		if ($this->dataVersion === null)
			$this->dataVersion = $this->model->CurrentDataVersion();
		return $this->dataVersion;
	}

	public function Definitions() : Definitions
	{
		if ($this->definitions === null)
			$this->definitions = new Definitions();
		return $this->definitions;
	}

	public function Places() : PublishedPlaces
	{
		if ($this->places === null)
			$this->places = new PublishedPlaces($this->Definitions());
		return $this->places;
	}

	public function Composer() : Composer
	{
		if ($this->composer === null)
			$this->composer = new Composer($this->Definitions(), $this->Places());
		return $this->composer;
	}

	/** Tipo de delimitación del lugar, o nulo si no admite videografías. */
	public function TypeFor(int $itemId) : ?string
	{
		Profiling::BeginTimer();
		$tipo = $this->Places()->TypeOf($itemId);
		if ($tipo === null)
		{
			Profiling::EndTimer();
			return null;
		}
		if (!$this->Places()->HasEnoughData($tipo, $this->Places()->Obtener($tipo, (string) $itemId)))
		{
			Profiling::EndTimer();
			return null;
		}
		Profiling::EndTimer();
		return $tipo;
	}

	/** Temas que se pueden componer para el lugar, en el orden en que se ofrecen. */
	public function TopicsFor(int $itemId) : array
	{
		Profiling::BeginTimer();
		$tipo = $this->TypeFor($itemId);
		if ($tipo === null)
		{
			Profiling::EndTimer();
			return [];
		}
		$result = array_keys($this->Composer()->Temas($tipo, (string) $itemId));
		Profiling::EndTimer();
		return $result;
	}

	/** El guion guardado, o uno nuevo que queda guardado. Nulo si no hay datos para componerlo. */
	public function Get(int $itemId, string $topic) : ?array
	{
		Profiling::BeginTimer();
		$topicId = $this->model->TopicId($topic);
		$placeId = $this->Places()->PlaceId($itemId);
		if ($topicId === null || $placeId === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$stored = $this->model->Find($placeId, $topicId);
		if ($stored !== null)
		{
			if (intval($stored['vsc_data_version']) < $this->DataVersion())
				$result = $this->Update($stored, $itemId, $topic);
			else
				$result = self::Decode($stored['vsc_script'], $stored['vsc_hash']);
			Profiling::EndTimer();
			return $result;
		}

		$script = $this->Compose($itemId, $topic, [], 0);
		if ($script === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = $this->Save($placeId, $topicId, $script);
		Profiling::EndTimer();
		return $result;
	}

	/** Recompone con las mismas elecciones. Si ya no hay datos, la borra y devuelve nulo. */
	private function Update(array $stored, int $itemId, string $topic) : ?array
	{
		Profiling::BeginTimer();
		$previous = self::Decode($stored['vsc_script'], $stored['vsc_hash']);
		$choices = json_decode($stored['vsc_choices'], true, 512, JSON_THROW_ON_ERROR);
		$current = $this->Compose($itemId, $topic, $choices['elecciones'], $choices['vuelta']);
		if ($current === null)
		{
			$this->model->Delete(intval($stored['vsc_id']));
			$result = null;
		}
		elseif (Regeneration::Compare($previous, $current) === Regeneration::UNCHANGED)
		{
			$this->model->MarkCurrent(intval($stored['vsc_id']), $this->DataVersion());
			$result = $previous;
		}
		else
			$result = $this->Save(intval($stored['vsc_place_id']), intval($stored['vsc_videography_topic_id']), $current);
		Profiling::EndTimer();
		return $result;
	}

	public function MarkCurrent(int $id) : void
	{
		$this->model->MarkCurrent($id, $this->DataVersion());
	}

	public function Compose(int $itemId, string $topic, array $previousChoices, int $round, ?string $template = null) : ?array
	{
		Profiling::BeginTimer();
		$tipo = $this->TypeFor($itemId);
		if ($tipo === null || !in_array($topic, $this->Definitions()->delimitaciones[$tipo]['sintesis'], true))
		{
			Profiling::EndTimer();
			return null;
		}
		$result = $this->Composer()->Componer($tipo, (string) $itemId, $topic, $template, $previousChoices, $round);
		Profiling::EndTimer();
		return $result;
	}

	public function Save(int $placeId, int $topicId, array $script) : array
	{
		Profiling::BeginTimer();
		$hash = self::Hash($script);
		$this->model->Save($placeId, $topicId, [
			'script' => gzencode(self::Json($script)),
			'cover' => self::Json(self::Cover($script)),
			'choices' => self::Json(['elecciones' => $script['elecciones'], 'vuelta' => $script['vuelta']]),
			'hash' => $hash, 'dataDate' => $this->model->DataDate(), 'dataVersion' => $this->DataVersion(),
		]);
		$script['huella'] = $hash;
		Profiling::EndTimer();
		return $script;
	}

	/** Descarta las elecciones y hace otro sorteo. */
	public function Redo(int $itemId, string $topic) : ?array
	{
		Profiling::BeginTimer();
		$topicId = $this->model->TopicId($topic);
		$placeId = $this->Places()->PlaceId($itemId);
		if ($topicId === null || $placeId === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$round = 1;
		$stored = $this->model->Find($placeId, $topicId);
		if ($stored !== null)
		{
			$choices = json_decode($stored['vsc_choices'], true, 512, JSON_THROW_ON_ERROR);
			$round = $choices['vuelta'] + 1;
		}
		$script = $this->Compose($itemId, $topic, [], $round);
		if ($script === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = $this->Save($placeId, $topicId, $script);
		Profiling::EndTimer();
		return $result;
	}

	public static function Decode(string $compressed, string $hash) : array
	{
		$script = json_decode(gzdecode($compressed), true, 512, JSON_THROW_ON_ERROR);
		$script['huella'] = $hash;
		return $script;
	}

	/** Lo que alcanza para dibujar la portada sin leer el guion completo. */
	public static function Cover(array $script) : array
	{
		$mapa = $script['mapa'];
		$escena = null;
		if (isset($script['escenas']['portada']))
			$escena = $script['escenas']['portada'];
		// Los vecinos solo se dibujan cuando la portada se acerca al lugar.
		if ($escena === null || !isset($escena['mapa']) || !str_starts_with($escena['mapa']['vista'], 'lugar'))
			$mapa = ['provincias' => $mapa['provincias'], 'anillos' => $mapa['anillos'], 'centro' => $mapa['centro'],
				'vecinos' => [], 'marco' => null];
		return ['id' => $script['id'], 'tema' => $script['tema'], 'portada' => $script['portada'], 'estilo' => $script['estilo'],
			'volanta' => $script['volanta'], 'titulo' => $script['titulo'], 'lugar' => $script['lugar'], 'mapa' => $mapa,
			'escena' => $escena];
	}

	public static function Hash(array $script) : string
	{
		unset($script['definiciones'], $script['huella']);
		return sha1(self::Json($script));
	}

	public static function Json(array $value) : string
	{
		return json_encode($value, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
	}
}
