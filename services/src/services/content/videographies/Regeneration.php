<?php

namespace helena\services\content\videographies;

use helena\db\content\VideographyScriptModel;

/** Vuelve a componer las videografías guardadas después de cambiar datos o textos, conservando sus elecciones. */
class Regeneration
{
	public const BATCH = 40;
	private const UNCHANGED = 'iguales';
	private const FIGURES = 'cifras';
	private const CONTENT = 'contenido';
	private const REMOVED = 'retiradas';
	/** Proporción de cambios en un tema a partir de la cual hace falta que un administrador confirme. */
	private const CONFIRMATION_THRESHOLD = 0.2;
	private const IGNORED_IN_COMPARISON = ['definiciones' => true, 'formato' => true, 'elecciones' => true, 'vuelta' => true,
		'huella' => true];

	private VideographyStore $store;
	private VideographyScriptModel $model;

	public function __construct(VideographyStore $store)
	{
		$this->store = $store;
		$this->model = new VideographyScriptModel();
	}

	public static function EmptyReport() : array
	{
		return ['afterId' => 0, 'done' => false, 'topics' => []];
	}

	/** Procesa un tramo y acumula el resultado en el informe. Con «apply» en falso solo informa. */
	public function RunBatch(array $report, bool $apply) : array
	{
		$rows = $this->model->Stored($report['afterId'], self::BATCH);
		foreach ($rows as $row)
		{
			$result = $this->Regenerate($row, $apply);
			if (!isset($report['topics'][$row['vto_key']]))
				$report['topics'][$row['vto_key']] = [self::UNCHANGED => 0, self::FIGURES => 0, self::CONTENT => 0, self::REMOVED => 0];
			$report['topics'][$row['vto_key']][$result]++;
			$report['afterId'] = intval($row['vsc_id']);
		}
		$report['done'] = count($rows) < self::BATCH;
		return $report;
	}

	private function Regenerate(array $row, bool $apply) : string
	{
		$itemId = intval($row['cpc_clipping_region_item_id']);
		$stored = VideographyStore::Decode($row['vsc_script'], $row['vsc_hash']);
		$choices = json_decode($row['vsc_choices'], true, 512, JSON_THROW_ON_ERROR);
		$current = $this->store->Compose($itemId, $row['vto_key'], $choices['elecciones'], $choices['vuelta']);
		$result = self::Compare($stored, $current);
		if ($apply && $result === self::REMOVED)
			$this->model->Delete(intval($row['vsc_id']));
		elseif ($apply && $result !== self::UNCHANGED)
			$this->store->Save(intval($row['vsc_place_id']), intval($row['vsc_videography_topic_id']), $current);
		return $result;
	}

	/** «cifras»: mismas elecciones con otros valores; «contenido»: cambió alguna frase, gráfico o escena. */
	public static function Compare(array $stored, ?array $current) : string
	{
		if ($current === null)
			return self::REMOVED;
		$comparableStored = array_diff_key($stored, self::IGNORED_IN_COMPARISON);
		$comparableCurrent = array_diff_key($current, self::IGNORED_IN_COMPARISON);
		if (VideographyStore::Json($comparableStored) === VideographyStore::Json($comparableCurrent))
			return self::UNCHANGED;
		if ($stored['elecciones'] == $current['elecciones'])
			return self::FIGURES;
		return self::CONTENT;
	}

	public static function NeedsConfirmation(array $report) : bool
	{
		foreach ($report['topics'] as $counts)
		{
			$total = array_sum($counts);
			if ($total > 0 && ($total - $counts[self::UNCHANGED]) / $total > self::CONFIRMATION_THRESHOLD)
				return true;
		}
		return false;
	}
}
