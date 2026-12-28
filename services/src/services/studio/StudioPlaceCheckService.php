<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;
use helena\db\content\PlaceModel;
use helena\entities\frontend\geometries\Frame;
use helena\services\common\BaseService;
use helena\services\content\calculation\SourceGroups;
use helena\services\frontend\SelectedMetricService;
use helena\services\frontend\SummaryService;
use helena\services\content\SearchQuery;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Compara los valores calculados de un lugar con los que el visor obtiene para la misma delimitación. */
class StudioPlaceCheckService extends BaseService
{
	private const TOLERANCE = 0.5;

	private array $summaries = [];

	public function SearchPlaces(string $text) : array
	{
		Profiling::BeginTimer();
		$words = (new SearchQuery($text, []))->Words;
		if (count($words) === 0)
		{
			Profiling::EndTimer();
			return [];
		}
		$conditions = implode(' AND ', array_fill(0, count($words), 'cpc_search_text LIKE ?'));
		$params = array_map(fn ($word) => '%' . addcslashes($word, '%_\\') . '%', $words);
		$result = App::Db()->fetchAll("SELECT cpc_clipping_region_item_id AS Id, cpc_caption AS Caption, cpl_caption AS LevelCaption
			FROM content_place JOIN content_place_level ON cpl_id = cpc_place_level_id
			WHERE cpc_has_page = 1 AND $conditions ORDER BY cpc_population DESC LIMIT 20", $params);
		Profiling::EndTimer();
		return $result;
	}

	public function CheckPlace(int $itemId) : array
	{
		Profiling::BeginTimer();
		$place = (new PlaceModel())->FindByItem($itemId);
		if ($place === null)
			throw new PublicException('No hay una ficha para ese lugar.');
		$sources = (new PlaceCalculationModel())->ConfirmedSources();
		$groups = SourceGroups::Build($sources, App::Settings()->Content()->ReferenceMeasure);
		$rows = [];
		foreach ($groups as $group)
			$rows[] = $this->CheckGroup($itemId, intval($place['PlaceId']), $group);
		Profiling::EndTimer();
		return ['Rows' => $rows];
	}

	private function CheckGroup(int $itemId, int $placeId, array $group) : array
	{
		Profiling::BeginTimer();
		$labels = App::Db()->fetchAssoc("SELECT cme_caption, cmc_caption, mvr_metric_id, mvv_metric_version_level_id
			FROM content_measure_category
			JOIN content_measure ON cme_id = cmc_measure_id
			JOIN metric_version ON mvr_id = ?
			JOIN variable ON mvv_id = ?
			WHERE cmc_id = ?", [$group['VersionId'], $group['Terms'][0]['VariableId'], $group['CategoryId']]);
		$items = $this->ViewerSummary($itemId, intval($labels['mvr_metric_id']), $group['VersionId'],
			intval($labels['mvv_metric_version_level_id']));
		[$viewerValue, $viewerTotal] = SourceGroups::ValueAndTotal($group, $this->RowFromSummary($group, $items));

		$stored = App::Db()->fetchAssoc("SELECT cpv_value, cpv_total FROM content_place_value
			JOIN content_edition ON ced_id = cpv_edition_id
			WHERE cpv_place_id = ? AND cpv_measure_category_id = ? AND ced_edition = ?", [$placeId, $group['CategoryId'], $group['Edition']]);
		$computed = null;
		$computedTotal = null;
		$differs = false;
		if ($stored !== null && $stored !== false)
		{
			$computed = floatval($stored['cpv_value']);
			if ($stored['cpv_total'] !== null)
				$computedTotal = floatval($stored['cpv_total']);
			$differs = $this->Differs($computed, $viewerValue) || $this->Differs($computedTotal, $viewerTotal);
		}
		$result = [
			'Measure' => $labels['cme_caption'], 'Category' => $labels['cmc_caption'], 'Edition' => $group['Edition'],
			'Computed' => $computed, 'ComputedTotal' => $computedTotal,
			'Viewer' => $viewerValue, 'ViewerTotal' => $viewerTotal, 'Differs' => $differs,
		];
		Profiling::EndTimer();
		return $result;
	}

	private function Differs(?float $computed, ?float $viewer) : bool
	{
		if ($computed === null || $viewer === null)
			return false;
		return abs($computed - $viewer) > self::TOLERANCE;
	}

	private function ViewerSummary(int $itemId, int $metricId, int $versionId, int $levelId) : array
	{
		$key = $versionId . '-' . $levelId;
		if (!array_key_exists($key, $this->summaries))
		{
			$frame = new Frame();
			$frame->ClippingRegionIds = [$itemId];
			$partition = $this->MandatoryPartition($metricId, $versionId, $levelId);
			$this->summaries[$key] = (new SummaryService())->GetSummary($frame, $metricId, $versionId, $levelId, null, null, $partition)->Items;
		}
		return $this->summaries[$key];
	}

	private function MandatoryPartition(int $metricId, int $versionId, int $levelId) : ?int
	{
		$level = (new SelectedMetricService())->GetSelectedMetric($metricId)->GetVersion($versionId)->GetLevel($levelId);
		if ($level->Partitions && $level->Partitions->Mandatory)
			return intval($level->Partitions->Values[0]['Value']);
		return null;
	}

	/** Arma, con las filas del visor, la misma fila agregada que usa el cálculo. */
	private function RowFromSummary(array $group, array $items) : array
	{
		$row = ['Value' => 0, 'Total' => 0, 'Elements' => 0];
		foreach ($group['Terms'] as $position => $term)
		{
			foreach ($items as $item)
			{
				if (intval($item->VariableId) === $term['VariableId'])
				{
					$row['Value'] += $term['Factor'] * floatval($item->Value);
					if ($position === 0)
					{
						$row['Total'] += floatval($item->Total);
						$row['Elements'] += intval($item->Count);
					}
				}
			}
		}
		return $row;
	}
}
