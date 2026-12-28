<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;

/** Calcula un dato (categoría y edición) para todos los lugares de un nivel. */
class ValueCalculator
{
	// Una medida que cubre menos de esta parte de la población del lugar no se muestra.
	private const MIN_COVERAGE = 0.9;

	/** Devuelve cuántos valores aparecieron, cambiaron o dejaron de estar. */
	public function Calculate(array $group, array $level) : int
	{
		$editionId = EditionRegistry::Require($group['Edition']);
		$isReference = $group['MeasureKey'] === App::Settings()->Content()->ReferenceMeasure;
		$model = new PlaceCalculationModel();
		$regionIds = null;
		if (intval($level['IsCountry']) !== 1)
			$regionIds = $model->RegionIdsOfBoundary($level['BoundaryId']);

		$rows = $model->Aggregate($group['DatasetTable'], $group['Terms'], $regionIds);
		$places = $this->PlacesByItem(intval($level['Id']), $regionIds === null);
		$covered = [];
		if (!$isReference && $group['Kind'] !== 'C')
			$covered = $this->CoveredPopulations(intval($level['Id']), $editionId);

		$previous = $this->StoredValues($group['CategoryId'], $editionId, intval($level['Id']));
		$changed = 0;
		// La porción se reemplaza entera: el sitio nunca ve un cálculo a medias.
		App::Db()->begin();
		$this->Delete($group['CategoryId'], $editionId, intval($level['Id']));
		foreach ($rows as $row)
		{
			$itemId = intval($row['ItemId']);
			if (array_key_exists($itemId, $places))
			{
				$placeId = $places[$itemId];
				if ($this->IsCovered($row, $covered, $placeId))
				{
					$stored = $this->Insert($group, $row, $placeId, $editionId);
					if (!array_key_exists($placeId, $previous) || $previous[$placeId] != $stored)
						$changed++;
					unset($previous[$placeId]);
				}
				if ($isReference)
					$this->SaveEdition($placeId, $editionId, $row);
			}
		}
		App::Db()->commit();
		return $changed + count($previous);
	}

	private function StoredValues(int $categoryId, int $editionId, int $levelId) : array
	{
		$rows = App::Db()->fetchAll("SELECT cpv_place_id, cpv_value, cpv_total FROM content_place_value
			JOIN content_place ON cpc_id = cpv_place_id
			WHERE cpv_measure_category_id = ? AND cpv_edition_id = ? AND cpc_place_level_id = ?", [$categoryId, $editionId, $levelId]);
		$values = [];
		foreach ($rows as $row)
		{
			$total = null;
			if ($row['cpv_total'] !== null)
				$total = floatval($row['cpv_total']);
			$values[intval($row['cpv_place_id'])] = [floatval($row['cpv_value']), $total];
		}
		return $values;
	}

	/** El país no usa recorte: su única fila agregada viene con ítem 0. */
	private function PlacesByItem(int $levelId, bool $isCountry) : array
	{
		$rows = App::Db()->fetchAll("SELECT cpc_id, cpc_clipping_region_item_id FROM content_place WHERE cpc_place_level_id = ?", [$levelId]);
		$places = [];
		foreach ($rows as $row)
		{
			$itemId = intval($row['cpc_clipping_region_item_id']);
			if ($isCountry)
				$itemId = 0;
			$places[$itemId] = intval($row['cpc_id']);
		}
		return $places;
	}

	private function CoveredPopulations(int $levelId, int $editionId) : array
	{
		$rows = App::Db()->fetchAll("SELECT cpe_place_id, cpe_covered_population FROM content_place_edition
			JOIN content_place ON cpc_id = cpe_place_id WHERE cpc_place_level_id = ? AND cpe_edition_id = ?", [$levelId, $editionId]);
		$covered = [];
		foreach ($rows as $row)
			$covered[intval($row['cpe_place_id'])] = floatval($row['cpe_covered_population']);
		return $covered;
	}

	private function IsCovered(array $row, array $covered, int $placeId) : bool
	{
		if (!array_key_exists($placeId, $covered) || $row['Population'] === null || $covered[$placeId] <= 0)
			return true;
		return floatval($row['Population']) >= self::MIN_COVERAGE * $covered[$placeId];
	}

	private function Delete(int $categoryId, int $editionId, int $levelId) : void
	{
		App::Db()->execute("DELETE content_place_value FROM content_place_value JOIN content_place ON cpc_id = cpv_place_id
			WHERE cpv_measure_category_id = ? AND cpv_edition_id = ? AND cpc_place_level_id = ?", [$categoryId, $editionId, $levelId]);
	}

	private function Insert(array $group, array $row, int $placeId, int $editionId) : array
	{
		[$value, $total] = SourceGroups::ValueAndTotal($group, $row);
		App::Db()->execute("INSERT INTO content_place_value (cpv_place_id, cpv_measure_category_id, cpv_edition_id, cpv_value, cpv_total)
			VALUES (?, ?, ?, ?, ?)", [$placeId, $group['CategoryId'], $editionId, $value, $total]);
		if ($total !== null)
			$total = floatval($total);
		return [floatval($value), $total];
	}

	private function SaveEdition(int $placeId, int $editionId, array $row) : void
	{
		App::Db()->execute("INSERT INTO content_place_edition (cpe_place_id, cpe_edition_id, cpe_is_comparable, cpe_area_m2,
				cpe_covered_population)
			VALUES (?, ?, 1, ?, ?)
			ON DUPLICATE KEY UPDATE cpe_area_m2 = VALUES(cpe_area_m2), cpe_covered_population = VALUES(cpe_covered_population)",
			[$placeId, $editionId, $row['Area'], $row['Population']]);
	}
}
