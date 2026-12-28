<?php

namespace helena\services\content\places;

use helena\classes\App;
use helena\db\content\PlaceModel;

/** Valores calculados de un grupo de lugares, y qué edición corresponde mostrar de cada medida. */
class PlaceValues
{
	private array $values = [];
	private array $editionDates = [];
	private array $measures = [];
	private array $referenceEditions;

	public function __construct(PlaceModel $model, array $placeIds)
	{
		foreach ($model->Values($placeIds) as $row)
		{
			$total = null;
			if ($row['Total'] !== null)
				$total = floatval($row['Total']);
			$this->values[$row['PlaceId']][$row['CategoryId']][$row['Edition']] = [floatval($row['Value']), $total];
		}
		foreach ($model->Editions() as $edition)
			$this->editionDates[$edition['Edition']] = $edition['Date'];
		foreach ($model->Measures() as $measure)
		{
			$measure['Categories'] = [];
			$this->measures[intval($measure['Id'])] = $measure;
		}
		foreach ($model->Categories() as $category)
			$this->measures[intval($category['MeasureId'])]['Categories'][] = $category;
		$this->referenceEditions = $model->ReferenceEditions(App::Settings()->Content()->ReferenceMeasure);
	}

	public function Measures() : array
	{
		return $this->measures;
	}

	public function ReferenceEditions() : array
	{
		return $this->referenceEditions;
	}

	public function IsLatest(string $edition) : bool
	{
		return count($this->referenceEditions) > 0 && $this->referenceEditions[0]['Edition'] === $edition;
	}

	public function PreviousEdition(string $edition) : ?string
	{
		foreach ($this->referenceEditions as $position => $reference)
		{
			if ($reference['Edition'] === $edition && $position + 1 < count($this->referenceEditions))
				return $this->referenceEditions[$position + 1]['Edition'];
		}
		return null;
	}

	public function MeasureByKey(string $key) : ?array
	{
		foreach ($this->measures as $measure)
		{
			if ($measure['Key'] === $key)
				return $measure;
		}
		return null;
	}

	/** El conteo de ubicaciones que divide a una medida de razón. */
	public function CountMeasureOf(array $ratioMeasure) : ?array
	{
		foreach ($this->measures as $measure)
		{
			if ($measure['Kind'] === 'C' && $measure['MetricId'] == $ratioMeasure['MetricId'])
				return $measure;
		}
		return null;
	}

	/**
	 * Con la edición más reciente de referencia se muestra la última de cada medida, aunque sea de
	 * otro año; con las anteriores, solo la de la misma edición.
	 */
	public function EditionOf(array $measure, int $placeId, string $referenceEdition) : ?string
	{
		$source = $measure;
		if ($measure['Kind'] === 'R')
			$source = $this->CountMeasureOf($measure);
		if ($source === null || count($source['Categories']) === 0)
			return null;
		$editions = $this->values[$placeId][$source['Categories'][0]['Id']] ?? [];
		if (!$this->IsLatest($referenceEdition))
		{
			if (array_key_exists($referenceEdition, $editions))
				return $referenceEdition;
			return null;
		}
		$latest = null;
		foreach (array_keys($editions) as $edition)
		{
			$edition = strval($edition);
			if ($latest === null || $this->editionDates[$edition] > $this->editionDates[$latest])
				$latest = $edition;
		}
		return $latest;
	}

	public function Value(int $placeId, int $categoryId, string $edition) : ?array
	{
		return $this->values[$placeId][$categoryId][$edition] ?? null;
	}

	/** Valor de una medida simple (población, hogares). */
	public function Single(int $placeId, string $measureKey, string $edition) : ?float
	{
		$measure = $this->MeasureByKey($measureKey);
		if ($measure === null || count($measure['Categories']) === 0)
			return null;
		$value = $this->Value($placeId, intval($measure['Categories'][0]['Id']), $edition);
		if ($value === null)
			return null;
		return $value[0];
	}

	/**
	 * Valores de un lugar en una medida, por categoría: [cantidad, base]. Null si le falta alguna.
	 * En las razones la cantidad es la población de la edición de referencia y la base, las ubicaciones.
	 */
	public function MeasureValues(array $measure, int $placeId, string $edition, string $referenceEdition) : ?array
	{
		if ($measure['Kind'] === 'R')
			return $this->RatioValues($measure, $placeId, $edition, $referenceEdition);
		$values = [];
		foreach ($measure['Categories'] as $category)
		{
			$value = $this->Value($placeId, intval($category['Id']), $edition);
			if ($value === null)
				return null;
			$values[] = $value;
		}
		return $values;
	}

	private function RatioValues(array $measure, int $placeId, string $edition, string $referenceEdition) : ?array
	{
		$count = $this->CountMeasureOf($measure);
		$numerator = $this->measures[intval($measure['RatioMeasureId'])] ?? null;
		if ($count === null || $numerator === null)
			return null;
		$places = $this->Value($placeId, intval($count['Categories'][0]['Id']), $edition);
		$amount = $this->Single($placeId, $numerator['Key'], $referenceEdition);
		if ($places === null || $places[0] <= 0 || $amount === null)
			return null;
		return [[$amount, $places[0]]];
	}
}
