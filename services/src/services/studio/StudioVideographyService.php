<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\db\content\VideographyAdminModel;
use helena\db\content\VideographyDefinitionsModel;
use helena\db\content\VideographyScriptModel;
use helena\services\common\BaseService;
use helena\services\content\ContentInvalidation;
use helena\services\content\videographies\DefinitionsImporter;
use helena\services\content\videographies\Regeneration;
use helena\services\content\videographies\VideographyStore;
use helena\services\content\videographies\VoiceLibrary;
use minga\framework\PublicException;

/** Revisión de textos y reglas de las videografías, recálculo y voz. */
class StudioVideographyService extends BaseService
{
	private const STATUSES = ['A' => true, 'P' => true, 'R' => true];
	private const PLACE_RESULTS = 20;
	private const PLACES_PER_STEP = 5;
	private const INDICATOR_FIELDS = ['Caption' => 'vin_caption', 'ShortCaption' => 'vin_short_caption',
		'MinimumChange' => 'vin_minimum_change', 'Highlight' => 'vin_highlight', 'IsSensitive' => 'vin_is_sensitive',
		'VoiceUnit' => 'vin_voice_unit', 'VoiceSingular' => 'vin_voice_singular', 'VoicePlural' => 'vin_voice_plural',
		'VoiceSubject' => 'vin_voice_subject'];
	private const LEVEL_FIELDS = ['Label' => 'vpl_label', 'Gender' => 'vpl_gender', 'VoicePlace' => 'vpl_voice_place',
		'VoiceOfPlace' => 'vpl_voice_of_place', 'VoiceInPlace' => 'vpl_voice_in_place', 'VoicePeers' => 'vpl_voice_peers',
		'TitleFormat' => 'vpl_title_format'];
	private const NULLABLE_FIELDS = ['ShortCaption' => true, 'MinimumChange' => true, 'Highlight' => true, 'VoiceUnit' => true,
		'VoiceSingular' => true, 'VoicePlural' => true, 'VoiceSubject' => true, 'TitleFormat' => true];

	private VideographyAdminModel $model;

	public function __construct()
	{
		$this->model = new VideographyAdminModel();
	}

	public function GetOverview() : array
	{
		$scripts = new VideographyScriptModel();
		return ['IsLoaded' => (new VideographyDefinitionsModel())->HasDefinitions(), 'Stored' => $scripts->Count(),
			'Expired' => $scripts->CountExpired(), 'PlacesWithoutAny' => $scripts->CountPlacesWithoutAny(),
			'Voice' => (new VoiceLibrary())->Status(), 'Topics' => $this->TopicCaptions()];
	}

	private function TopicCaptions() : array
	{
		$captions = [];
		foreach ((new VideographyDefinitionsModel())->Topics() as $topic)
			$captions[$topic['vto_key']] = $topic['vto_caption'];
		return $captions;
	}

	public function ImportDefinitions() : array
	{
		$importer = new DefinitionsImporter();
		$skipped = $importer->ImportInitial(DefinitionsImporter::ReadFolder(DefinitionsImporter::DefaultFolder()));
		return ['Skipped' => $skipped];
	}

	public function ImportProposals() : array
	{
		$importer = new DefinitionsImporter();
		$added = $importer->ImportProposals(DefinitionsImporter::ReadFolder(DefinitionsImporter::DefaultFolder()));
		return ['Added' => $added];
	}

	public function GetTexts() : array
	{
		return ['Texts' => $this->model->Texts(), 'Usage' => $this->TextUsage()];
	}

	/** Cuántas videografías guardadas usan cada frase, con un ejemplo de cada una. */
	private function TextUsage() : array
	{
		$usage = [];
		$scripts = new VideographyScriptModel();
		$afterId = 0;
		do
		{
			$rows = $scripts->Stored($afterId, Regeneration::BATCH * 10);
			foreach ($rows as $row)
			{
				foreach (VideographyStore::Decode($row['vsc_script'], $row['vsc_hash'])['lineas'] as $line)
				{
					if (!isset($usage[$line['frase']]))
						$usage[$line['frase']] = ['Count' => 0, 'Example' => $line['texto']];
					$usage[$line['frase']]['Count']++;
				}
				$afterId = intval($row['vsc_id']);
			}
		}
		while (count($rows) > 0);
		return $usage;
	}

	private function TextOrFail(int $id) : array
	{
		$text = $this->model->Text($id);
		if ($text === null)
			throw new PublicException('El texto no existe.');
		return $text;
	}

	public function UpdateText(int $id, string $text) : array
	{
		$this->TextOrFail($id);
		$this->model->UpdateText($id, self::Required($text));
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	public function ProposeText(int $sourceId, string $text) : array
	{
		$this->model->InsertProposal($this->TextOrFail($sourceId), self::Required($text));
		return ['Status' => 'OK'];
	}

	private static function Required(string $text) : string
	{
		$text = trim($text);
		if ($text === '')
			throw new PublicException('El texto no puede quedar vacío.');
		return $text;
	}

	public function SetTextStatus(array $ids, string $status) : array
	{
		if (!isset(self::STATUSES[$status]))
			throw new PublicException('El estado no es válido.');
		$ids = array_map('intval', $ids);
		if ($status !== 'A')
		{
			foreach ($ids as $id)
			{
				$text = $this->TextOrFail($id);
				if ($text['vtx_status'] === 'A' && $this->model->ApprovedSiblings($text) === 0)
					throw new PublicException('No se puede retirar «' . $text['vtx_text'] . '»: es el único texto aprobado de su caso.');
			}
		}
		$this->model->SetTextStatus($ids, $status);
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	public function GetIndicators() : array
	{
		return ['Indicators' => $this->model->Indicators()];
	}

	public function UpdateIndicator(int $id, array $fields) : array
	{
		$this->model->UpdateRow('content_videography_indicator', 'vin_id', $id, self::Columns($fields, self::INDICATOR_FIELDS));
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	public function GetLevels() : array
	{
		return ['Levels' => $this->model->Levels()];
	}

	public function UpdateLevel(int $id, array $fields) : array
	{
		$this->model->UpdateRow('content_place_level_videography', 'vpl_id', $id, self::Columns($fields, self::LEVEL_FIELDS));
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	/** Solo se cambian los campos previstos; los opcionales vacíos quedan sin valor. */
	private static function Columns(array $fields, array $allowed) : array
	{
		$columns = [];
		foreach ($fields as $field => $value)
		{
			if (!isset($allowed[$field]))
				throw new PublicException('El campo «' . $field . '» no se puede modificar.');
			if (is_bool($value))
				$value = intval($value);
			if ($value === '' || $value === null)
			{
				if (!isset(self::NULLABLE_FIELDS[$field]))
					throw new PublicException('Complete el campo «' . $field . '».');
				$value = null;
			}
			$columns[$allowed[$field]] = $value;
		}
		if (count($columns) === 0)
			throw new PublicException('No hay cambios para guardar.');
		return $columns;
	}

	public function GetTemplates() : array
	{
		return ['Templates' => $this->model->Templates(), 'Styles' => $this->model->Styles()];
	}

	public function SetTemplateEnabled(int $id, bool $enabled) : array
	{
		$this->model->UpdateRow('content_videography_topic_template', 'vte_id', $id, ['vte_is_enabled' => intval($enabled)]);
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	public function SetStyleEnabled(int $id, bool $enabled) : array
	{
		if (!$enabled && $this->model->EnabledStylesOfSameKind($id) === 0)
			throw new PublicException('Debe quedar habilitada al menos una opción de cada clase.');
		$this->model->UpdateRow('content_videography_style', 'vsl_id', $id, ['vsl_is_enabled' => intval($enabled)]);
		ContentInvalidation::ExpireVideographies();
		return ['Status' => 'OK'];
	}

	public function SearchPlaces(string $text) : array
	{
		return ['Places' => $this->model->PlacesByCaption($text, self::PLACE_RESULTS)];
	}

	/** Compone sin guardar, con la plantilla pedida. */
	public function Preview(int $itemId, string $topic, ?string $template) : array
	{
		$store = new VideographyStore();
		$tipo = $store->TypeFor($itemId);
		if ($tipo === null)
			throw new PublicException('El lugar no tiene datos suficientes para una videografía.');
		if ($template !== null && !array_key_exists($template, $store->Composer()->PlantillasAplicables($tipo, (string) $itemId, $topic)))
			throw new PublicException('La plantilla no se puede aplicar a este lugar.');
		$script = $store->Compose($itemId, $topic, [], 0, $template);
		if ($script === null)
			throw new PublicException('No hay datos suficientes para componer este tema en el lugar.');
		return ['Script' => $script];
	}

	public function Redo(int $itemId, string $topic) : array
	{
		$script = (new VideographyStore())->Redo($itemId, $topic);
		if ($script === null)
			throw new PublicException('No hay datos suficientes para componer este tema en el lugar.');
		return ['Script' => $script];
	}

	/** La videografía que ve el público, con lo que se mezcla para su voz. */
	public function Diagnose(int $itemId, string $topic) : array
	{
		$script = (new VideographyStore())->Get($itemId, $topic);
		if ($script === null)
			throw new PublicException('No hay datos suficientes para componer este tema en el lugar.');
		$voice = new VoiceLibrary();
		$folder = rtrim(App::Settings()->Content()->MediaUrl, '/') . '/' . VoiceLibrary::FOLDER . '/';
		return ['Script' => $script, 'Lines' => $voice->Diagnose($script), 'IndexVersion' => $voice->IndexVersion(),
			'VoiceFolder' => $folder];
	}

	/** Un tramo de lugares: compone las videografías que les faltan y actualiza las vencidas. */
	public function CompleteStep(int $afterPlaceId) : array
	{
		$scripts = new VideographyScriptModel();
		$store = new VideographyStore();
		$places = $scripts->PlacesAfter($afterPlaceId, self::PLACES_PER_STEP);
		foreach ($places as $place)
		{
			$itemId = intval($place['ItemId']);
			// Los temas guardados se incluyen para retirar los que dejaron de tener datos.
			$topics = array_unique(array_merge($store->TopicsFor($itemId), $scripts->StoredTopics(intval($place['PlaceId']))));
			foreach ($topics as $topic)
				$store->Get($itemId, $topic);
			$afterPlaceId = intval($place['PlaceId']);
		}
		return ['AfterPlaceId' => $afterPlaceId, 'Done' => count($places) < self::PLACES_PER_STEP,
			'Processed' => count($places), 'Total' => $scripts->CountPlaces()];
	}

	/** Un tramo del recálculo. Se llama hasta que el informe indique que terminó. */
	public function RecalculateStep(?array $report, bool $apply) : array
	{
		if ($report === null)
			$report = Regeneration::EmptyReport();
		$report = (new Regeneration(new VideographyStore()))->RunBatch($report, $apply);
		return ['Report' => $report, 'Total' => (new VideographyScriptModel())->Count()];
	}
}
