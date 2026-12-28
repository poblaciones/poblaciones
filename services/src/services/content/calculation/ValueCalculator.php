<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;
use minga\framework\Profiling;

/**
 * Calcula, para todos los lugares, los datos que salen de un mismo dataset. La lectura del dataset es lo más
 * costoso: se hace una vez para todos sus datos y niveles, y las filas se escriben en tandas.
 */
class ValueCalculator
{
	// Una medida que cubre menos de esta parte de la población del lugar no se muestra.
	private const MIN_COVERAGE = 0.9;
	private const ROWS_PER_INSERT = 500;
	private const AGGREGATE_FIELDS = ['Value', 'Total', 'Elements', 'Area', 'Population'];

	/** Devuelve cuántos valores aparecieron, cambiaron o dejaron de estar. */
	public function Calculate(string $datasetTable, array $groups, array $levels) : int
	{
		$rowsByPlace = $this->RowsByPlace($datasetTable, $groups, $levels);
		$changed = 0;
		foreach ($groups as $position => $group)
			$changed += $this->ReplaceValues($group, $this->RowsOfGroup($rowsByPlace, $position));
		return $changed;
	}

	/** El país no usa recorte: su única fila agregada viene con ítem 0. */
	private function RowsByPlace(string $datasetTable, array $groups, array $levels) : array
	{
		Profiling::BeginTimer();
		$model = new PlaceCalculationModel();
		$regionIds = [];
		$countryLevelIds = [];
		foreach ($levels as $level)
		{
			if (intval($level['IsCountry']) === 1)
				$countryLevelIds[] = intval($level['Id']);
			else
				$regionIds = array_merge($regionIds, $model->RegionIdsOfBoundary($level['BoundaryId']));
		}

		$places = App::Db()->fetchAll("SELECT cpc_id, cpc_clipping_region_item_id, cpc_place_level_id FROM content_place");
		$placeByItem = [];
		$countryPlaceId = null;
		foreach ($places as $place)
		{
			if (in_array(intval($place['cpc_place_level_id']), $countryLevelIds, true))
				$countryPlaceId = intval($place['cpc_id']);
			else
				$placeByItem[intval($place['cpc_clipping_region_item_id'])] = intval($place['cpc_id']);
		}

		$rowsByPlace = [];
		if ($countryPlaceId !== null)
		{
			foreach ($model->Aggregate($datasetTable, $groups, null) as $row)
				$rowsByPlace[$countryPlaceId] = $row;
		}
		if (count($regionIds) > 0)
		{
			foreach ($model->Aggregate($datasetTable, $groups, array_values(array_unique($regionIds))) as $row)
			{
				$itemId = intval($row['ItemId']);
				if (array_key_exists($itemId, $placeByItem))
					$rowsByPlace[$placeByItem[$itemId]] = $row;
			}
		}
		Profiling::EndTimer();
		return $rowsByPlace;
	}

	private function RowsOfGroup(array $rowsByPlace, int $position) : array
	{
		$rows = [];
		foreach ($rowsByPlace as $placeId => $row)
		{
			if (intval($row['Elements_' . $position]) > 0)
			{
				foreach (self::AGGREGATE_FIELDS as $field)
					$rows[$placeId][$field] = $row[$field . '_' . $position];
			}
		}
		return $rows;
	}

	private function ReplaceValues(array $group, array $rows) : int
	{
		Profiling::BeginTimer();
		$editionId = EditionRegistry::Require($group['Edition']);
		$isReference = $group['MeasureKey'] === App::Settings()->Content()->ReferenceMeasure;
		$covered = [];
		if (!$isReference && $group['Kind'] !== 'C')
			$covered = $this->CoveredPopulations($editionId);

		$previous = $this->StoredValues($group['CategoryId'], $editionId);
		$values = [];
		$changed = 0;
		foreach ($rows as $placeId => $row)
		{
			if ($this->IsCovered($row, $covered, $placeId))
			{
				[$value, $total] = SourceGroups::ValueAndTotal($group, $row);
				$values[] = [$placeId, $group['CategoryId'], $editionId, $value, $total];
				if (!array_key_exists($placeId, $previous) || $previous[$placeId] != [$value, $total])
					$changed++;
				unset($previous[$placeId]);
			}
		}

		// El dato se reemplaza entero: el sitio nunca ve un cálculo a medias.
		App::Db()->begin();
		App::Db()->execute("DELETE FROM content_place_value WHERE cpv_measure_category_id = ? AND cpv_edition_id = ?",
			[$group['CategoryId'], $editionId]);
		$this->InsertInBatches("INSERT INTO content_place_value (cpv_place_id, cpv_measure_category_id, cpv_edition_id,
			cpv_value, cpv_total)", $values);
		if ($isReference)
			$this->SaveEditions($editionId, $rows);
		App::Db()->commit();
		$result = $changed + count($previous);
		Profiling::EndTimer();
		return $result;
	}

	private function StoredValues(int $categoryId, int $editionId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cpv_place_id, cpv_value, cpv_total FROM content_place_value
			WHERE cpv_measure_category_id = ? AND cpv_edition_id = ?", [$categoryId, $editionId]);
		$values = [];
		foreach ($rows as $row)
		{
			$total = null;
			if ($row['cpv_total'] !== null)
				$total = floatval($row['cpv_total']);
			$values[intval($row['cpv_place_id'])] = [floatval($row['cpv_value']), $total];
		}
		Profiling::EndTimer();
		return $values;
	}

	private function CoveredPopulations(int $editionId) : array
	{
		Profiling::BeginTimer();
		$rows = App::Db()->fetchAll("SELECT cpe_place_id, cpe_covered_population FROM content_place_edition
			WHERE cpe_edition_id = ?", [$editionId]);
		$covered = [];
		foreach ($rows as $row)
			$covered[intval($row['cpe_place_id'])] = floatval($row['cpe_covered_population']);
		Profiling::EndTimer();
		return $covered;
	}

	private function IsCovered(array $row, array $covered, int $placeId) : bool
	{
		if (!array_key_exists($placeId, $covered) || $row['Population'] === null || $covered[$placeId] <= 0)
			return true;
		return floatval($row['Population']) >= self::MIN_COVERAGE * $covered[$placeId];
	}

	private function SaveEditions(int $editionId, array $rows) : void
	{
		$editions = [];
		foreach ($rows as $placeId => $row)
			$editions[] = [$placeId, $editionId, 1, $row['Area'], $row['Population']];
		$this->InsertInBatches("INSERT INTO content_place_edition (cpe_place_id, cpe_edition_id, cpe_is_comparable, cpe_area_m2,
			cpe_covered_population)", $editions,
			" ON DUPLICATE KEY UPDATE cpe_area_m2 = VALUES(cpe_area_m2), cpe_covered_population = VALUES(cpe_covered_population)");
	}

	private function InsertInBatches(string $insert, array $rows, string $onDuplicate = '') : void
	{
		Profiling::BeginTimer();
		foreach (array_chunk($rows, self::ROWS_PER_INSERT) as $chunk)
		{
			$marks = '(' . implode(', ', array_fill(0, count($chunk[0]), '?')) . ')';
			$sql = $insert . ' VALUES ' . implode(', ', array_fill(0, count($chunk), $marks)) . $onDuplicate;
			App::Db()->execute($sql, array_merge(...$chunk));
		}
		Profiling::EndTimer();
	}
}
