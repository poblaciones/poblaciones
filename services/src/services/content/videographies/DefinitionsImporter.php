<?php

namespace helena\services\content\videographies;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;
use helena\db\content\VideographyDefinitionsModel;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** De los JSON a las tablas. La primera carga queda aprobada;
 *  las siguientes solo agregan redacciones nuevas como propuestas. */
class DefinitionsImporter
{
	public const FILES = ['sintesis', 'delimitaciones', 'indicadores', 'estrategias', 'fichas', 'plantillas', 'recursos'];
	private const APPROVED = 'A';
	private const PROPOSED = 'P';
	private const SITE_TOPICS = ['poblacion' => 'poblacion', 'hogares' => 'poblacion', 'vivienda' => 'habitat',
		'educacion' => 'educacion', 'trabajo' => 'trabajo', 'salud' => 'salud', 'cultura' => 'cultura', 'entorno' => 'habitat'];
	private const PRESENTATION_TOPIC = 'retrato';
	private const SCOPE_LEVELS = ['provincia' => 'provincias', 'localidad' => 'localidades'];
	private const CARD_COLUMNS = ['estrategia' => true, 'titulo' => true, 'indicador' => true, 'voz' => true];

	private VideographyDefinitionsModel $model;
	private string $textStatus = self::APPROVED;
	private int $addedTexts = 0;

	public function __construct()
	{
		$this->model = new VideographyDefinitionsModel();
	}

	public static function DefaultFolder() : string
	{
		return __DIR__ . '/definitions';
	}

	/** Lee los JSON de una carpeta, cada uno por su nombre. */
	public static function ReadFolder(string $folder) : array
	{
		$definitions = [];
		foreach (self::FILES as $name)
		{
			$text = file_get_contents($folder . '/' . $name . '.json');
			$definitions[$name] = json_decode($text, true, 512, JSON_THROW_ON_ERROR);
			unset($definitions[$name]['_ayuda']);
		}
		return $definitions;
	}

	/** Devuelve las delimitaciones omitidas porque su nivel de lugar no existe. */
	public function ImportInitial(array $definitions) : array
	{
		Profiling::BeginTimer();
		if ($this->model->HasDefinitions())
			throw new PublicException('Las definiciones ya están cargadas. Para agregar redacciones use la importación de propuestas.');

		$this->textStatus = self::APPROVED;
		App::Db()->begin();
		$topics = $this->ImportTopics($definitions['sintesis']);
		$skipped = $this->ImportPlaceLevels($definitions['delimitaciones'], $topics);
		$indicators = $this->ImportIndicators($definitions['indicadores'], $topics);
		$strategies = $this->ImportStrategies($definitions['estrategias']);
		$this->ImportCards($definitions['fichas'], $strategies, $indicators);
		$this->ImportTemplates($definitions['plantillas'], $topics);
		$this->ImportResources($definitions['recursos']);
		App::Db()->commit();
		Profiling::EndTimer();
		return $skipped;
	}

	/** Devuelve cuántas redacciones nuevas quedaron propuestas. */
	public function ImportProposals(array $definitions) : int
	{
		$this->textStatus = self::PROPOSED;
		$this->addedTexts = 0;
		$strategies = $this->model->IdsByKey('content_videography_strategy', 'vst_key', 'vst_id');
		$cards = $this->model->IdsByKey('content_videography_strategy_card', 'vca_key', 'vca_id');
		$templates = $this->model->IdsByKey('content_videography_topic_template', 'vte_key', 'vte_id');
		foreach ($definitions['estrategias'] as $key => $strategy)
		{
			if (isset($strategies[$key]))
				$this->AddPhrases(['vtx_videography_strategy_id' => $strategies[$key]], $strategy['casos']);
		}
		foreach ($definitions['fichas'] as $key => $card)
		{
			if (isset($cards[$key]))
				$this->AddCardTexts(intval($cards[$key]), $card);
		}
		foreach ($definitions['plantillas'] as $key => $template)
		{
			if ($key === '_cierres')
				$this->AddTexts([], 'cierre', '', $template);
			elseif (isset($templates[$key]))
				$this->AddTemplateTexts(intval($templates[$key]), $template);
		}
		return $this->addedTexts;
	}

	private function ImportTopics(array $topics) : array
	{
		$ids = [];
		$order = 0;
		foreach ($topics as $key => $topic)
		{
			$siteTopic = null;
			if (isset(self::SITE_TOPICS[$key]))
				$siteTopic = $this->model->MetricGroupId(self::SITE_TOPICS[$key]);
			$ids[$key] = $this->model->Insert('content_videography_topic', ['vto_key' => $key, 'vto_caption' => $topic['nombre'],
				'vto_icon' => $topic['icono'], 'vto_metric_group_id' => $siteTopic,
				'vto_is_presentation' => intval($key === self::PRESENTATION_TOPIC), 'vto_order' => $order]);
			$order++;
		}
		return $ids;
	}

	private function ImportPlaceLevels(array $definitions, array $topics) : array
	{
		$skipped = [];
		foreach ($definitions as $key => $definition)
		{
			$level = $this->model->PlaceLevel($key);
			if ($level === null)
				$skipped[] = $key;
			else
			{
				$levelVideographyId = $this->InsertPlaceLevel($key, intval($level['cpl_id']), null, $definition, $definition);
				$order = 0;
				foreach ($definition['sintesis'] as $topic)
				{
					$this->model->Insert('content_place_level_videography_topic', ['vpt_place_level_videography_id' => $levelVideographyId,
						'vpt_videography_topic_id' => $topics[$topic], 'vpt_order' => $order]);
					$order++;
				}
				$this->ImportExceptions($key, $level, $definition);
			}
		}
		return $skipped;
	}

	private function ImportExceptions(string $key, array $level, array $definition) : void
	{
		if (!isset($definition['excepciones']))
			return;
		$provinces = $this->model->PlaceLevel('provincias');
		if ($provinces === null)
			return;
		$regionIds = (new PlaceCalculationModel())->RegionIdsOfBoundary($provinces['cpl_boundary_id']);
		foreach ($definition['excepciones'] as $code => $exception)
		{
			$itemId = $this->model->ItemByCode($regionIds, (string) $code);
			if ($itemId !== null)
				$this->InsertPlaceLevel($key, intval($level['cpl_id']), $itemId, array_merge($definition, $exception), $definition);
		}
	}

	private function InsertPlaceLevel(string $key, int $levelId, ?int $exceptionItemId, array $definition, array $general) : int
	{
		$peersLevelId = null;
		if (isset(self::SCOPE_LEVELS[$general['ambito']]))
		{
			$peers = $this->model->PlaceLevel(self::SCOPE_LEVELS[$general['ambito']]);
			$peersLevelId = intval($peers['cpl_id']);
		}
		$partsLevelId = null;
		$partsVoice = null;
		if (isset($definition['partes']))
		{
			$parts = $this->model->PlaceLevel($definition['partes']['tipo']);
			if ($parts !== null)
			{
				$partsLevelId = intval($parts['cpl_id']);
				$partsVoice = $this->Json(['plural' => $definition['partes']['plural'], 'genero' => $definition['partes']['genero']]);
			}
		}
		$titleFormat = null;
		if (isset($definition['nombre_en_titulo']))
			$titleFormat = $definition['nombre_en_titulo'];
		$suffix = '';
		if ($exceptionItemId !== null)
			$suffix = '_' . $exceptionItemId;

		return $this->model->Insert('content_place_level_videography', [
			'vpl_key' => $key . $suffix, 'vpl_place_level_id' => $levelId,
			'vpl_exception_clipping_region_item_id' => $exceptionItemId, 'vpl_gender' => $definition['genero'],
			'vpl_label' => $definition['rotulo'], 'vpl_voice_place' => $definition['voz']['lugar'],
			'vpl_voice_of_place' => $definition['voz']['del_lugar'], 'vpl_voice_in_place' => $definition['voz']['en_lugar'],
			'vpl_voice_peers' => $definition['voz']['pares'], 'vpl_peers_place_level_id' => $peersLevelId,
			'vpl_references' => $this->Json($general['referencias']), 'vpl_parts_place_level_id' => $partsLevelId,
			'vpl_title_format' => $titleFormat, 'vpl_uses_article' => intval(isset($definition['con_articulo'])),
			'vpl_parts_voice' => $partsVoice,
		]);
	}

	private function ImportIndicators(array $indicators, array $topics) : array
	{
		$ids = [];
		foreach ($indicators as $key => $indicator)
			$ids[$key] = $this->model->Insert('content_videography_indicator', $this->IndicatorRow($key, $indicator, $topics));
		return $ids;
	}

	private function IndicatorRow(string $key, array $indicator, array $topics) : array
	{
		$row = ['vin_key' => $key, 'vin_measure_category_id' => $this->CategoryOf($key, $indicator['medida']),
			'vin_videography_topic_id' => null, 'vin_caption' => $indicator['nombre'], 'vin_unit' => $indicator['base'],
			'vin_icon' => $indicator['icono'], 'vin_is_sensitive' => intval(isset($indicator['sensible']))];
		if (isset($indicator['tema']))
			$row['vin_videography_topic_id'] = $topics[$indicator['tema']];
		if (isset($indicator['unidad']))
			$row['vin_unit'] = $indicator['unidad'];

		$columns = ['corto' => 'vin_short_caption', 'silueta' => 'vin_figure', 'cambio_minimo' => 'vin_minimum_change',
			'destacar' => 'vin_highlight'];
		foreach ($columns as $field => $column)
		{
			$row[$column] = null;
			if (isset($indicator[$field]))
				$row[$column] = $indicator[$field];
		}
		$voice = ['unidad' => 'vin_voice_unit', 'singular' => 'vin_voice_singular', 'plural' => 'vin_voice_plural',
			'sujeto' => 'vin_voice_subject'];
		foreach ($voice as $field => $column)
		{
			$row[$column] = null;
			if (isset($indicator['voz']))
				$row[$column] = $indicator['voz'][$field];
		}

		$options = [];
		foreach (['base', 'titulo', 'minimo', 'series_excluidas', 'auxiliar', 'calculo', 'base_de'] as $field)
		{
			if (isset($indicator[$field]))
				$options[$field] = $indicator[$field];
		}
		$row['vin_options'] = $this->Json($options);
		return $row;
	}

	/** «medida»: «clave» o «clave|categoría». Nula en los indicadores sin fuente publicada. */
	private function CategoryOf(string $indicatorKey, ?string $measure) : ?int
	{
		if ($measure === null)
			return null;
		$parts = explode('|', $measure);
		$category = '';
		if (count($parts) > 1)
			$category = $parts[1];
		$categoryId = $this->model->CategoryId($parts[0], $category);
		if ($categoryId === null)
		{
			throw new PublicException('Falta la medida «' . $measure . '» del indicador «' . $indicatorKey
				. '». Ejecute antes content_etapa4_medidas.sql.');
		}
		return $categoryId;
	}

	private function ImportStrategies(array $strategies) : array
	{
		$ids = [];
		foreach ($strategies as $key => $strategy)
		{
			$ids[$key] = $this->model->Insert('content_videography_strategy', ['vst_key' => $key,
				'vst_description' => $strategy['que_hace'], 'vst_need' => $strategy['necesidad']]);
			$this->AddPhrases(['vtx_videography_strategy_id' => $ids[$key]], $strategy['casos']);
		}
		return $ids;
	}

	private function ImportCards(array $cards, array $strategies, array $indicators) : void
	{
		foreach ($cards as $key => $card)
		{
			$indicatorId = null;
			if (isset($card['indicador']))
				$indicatorId = $indicators[$card['indicador']];
			$options = array_diff_key($card, self::CARD_COLUMNS);
			$encodedOptions = null;
			if (count($options) > 0)
				$encodedOptions = $this->Json($options);
			$cardId = $this->model->Insert('content_videography_strategy_card', ['vca_key' => $key,
				'vca_videography_strategy_id' => $strategies[$card['estrategia']], 'vca_videography_indicator_id' => $indicatorId,
				'vca_options' => $encodedOptions]);
			$this->AddCardTexts($cardId, $card);
		}
	}

	private function AddCardTexts(int $cardId, array $card) : void
	{
		$owner = ['vtx_videography_strategy_card_id' => $cardId];
		$this->AddTexts($owner, 'titulo', '', $card['titulo']);
		if (isset($card['voz']))
			$this->AddPhrases($owner, $card['voz']);
	}

	private function ImportTemplates(array $templates, array $topics) : void
	{
		foreach ($templates as $key => $template)
		{
			if ($key === '_cierres')
				$this->AddTexts([], 'cierre', '', $template);
			else
				$this->ImportTemplate($key, $template, $topics);
		}
	}

	private function ImportTemplate(string $key, array $template, array $topics) : void
	{
		$templateId = $this->model->Insert('content_videography_topic_template', ['vte_key' => $key,
			'vte_videography_topic_id' => $topics[$template['tema']], 'vte_caption' => $template['nombre'],
			'vte_icons' => $this->Json($template['iconos']), 'vte_requires' => $this->Json($template['requiere'])]);
		$order = 0;
		foreach ($template['secuencia'] as $step)
		{
			$this->model->Insert('content_videography_topic_template_step', ['vts_videography_topic_template_id' => $templateId,
				'vts_order' => $order, 'vts_cards' => $this->Json($step)]);
			$order++;
		}
		$this->AddTemplateTexts($templateId, $template);
	}

	private function AddTemplateTexts(int $templateId, array $template) : void
	{
		$owner = ['vtx_videography_topic_template_id' => $templateId];
		$this->AddTexts($owner, 'apertura', '', $template['apertura']);
		$this->AddTitles($owner, '', $template['titulos']);
		if (isset($template['titulo_de_nombre_largo']))
			$this->AddTitles($owner, 'nombre_largo', [$template['titulo_de_nombre_largo']]);
	}

	/** Volanta y título se guardan con el mismo orden, que es lo que las vuelve a unir. */
	private function AddTitles(array $owner, string $case, array $titles) : void
	{
		foreach ($titles as $order => $title)
		{
			$isNewPair = !$this->model->HasText($owner, 'titulo', $case, $title['titulo'])
				|| !$this->model->HasText($owner, 'volanta', $case, $title['volanta']);
			if ($isNewPair)
			{
				$this->InsertText($owner, 'volanta', $case, $title['volanta'], $order);
				$this->InsertText($owner, 'titulo', $case, $title['titulo'], $order);
			}
		}
	}

	private function AddPhrases(array $owner, array $cases) : void
	{
		foreach ($cases as $case => $phrases)
			$this->AddTexts($owner, 'frase', (string) $case, $phrases);
	}

	private function AddTexts(array $owner, string $purpose, string $case, array $texts) : void
	{
		foreach ($texts as $order => $text)
		{
			if (!$this->model->HasText($owner, $purpose, $case, $text))
				$this->InsertText($owner, $purpose, $case, $text, $order);
		}
	}

	private function InsertText(array $owner, string $purpose, string $case, string $text, int $order) : void
	{
		$storedCase = null;
		if ($case !== '')
			$storedCase = $case;
		$this->model->Insert('content_videography_text', array_merge($owner, ['vtx_purpose' => $purpose, 'vtx_case' => $storedCase,
			'vtx_text' => $text, 'vtx_order' => $order, 'vtx_status' => $this->textStatus]));
		$this->addedTexts++;
	}

	private function ImportResources(array $resources) : void
	{
		foreach ($resources as $need => $options)
		{
			if ($need === 'estilos')
				$this->ImportStyles($options);
			else
				$this->ImportNeed($need, $options);
		}
	}

	private function ImportNeed(string $need, array $options) : void
	{
		foreach ($options as $resource)
		{
			$requires = null;
			if (isset($resource['requiere']))
				$requires = $this->Json($resource['requiere']);
			$this->model->Insert('content_videography_resource', ['vre_need' => $need, 'vre_key' => $resource['recurso'],
				'vre_block' => $resource['bloque'], 'vre_weight' => $resource['peso'], 'vre_requires' => $requires,
				'vre_description' => $resource['descripcion']]);
		}
	}

	private function ImportStyles(array $styles) : void
	{
		foreach ($styles as $kind => $keys)
		{
			foreach ($keys as $key)
				$this->model->Insert('content_videography_style', ['vsl_kind' => $kind, 'vsl_key' => $key]);
		}
	}

	private function Json(mixed $value) : string
	{
		return json_encode($value, JSON_UNESCAPED_UNICODE | JSON_THROW_ON_ERROR);
	}
}
