<?php

namespace helena\services\content\calculation;

use helena\db\content\PlaceCalculationModel;
use minga\framework\Profiling;

/** Qué quedó desactualizado en los lugares. Solo consulta: sirve también para una tarea periódica. */
class CalculationStatus
{
	public function Get() : array
	{
		Profiling::BeginTimer();
		$model = new PlaceCalculationModel();
		$places = (new PlaceRegistry())->Differences();
		$pending = PlaceCalculation::PendingSources($model->ConfirmedSources(), $model->CalculatedVersionIds());
		$pendingVersions = count(array_unique(array_column($pending, 'VersionId')));
		$levelsChanged = PendingCalculations::ArePlacesPending();
		$result = ['NewPlaces' => $places['New'], 'RemovedPlaces' => $places['Removed'], 'ChangedPlaces' => $places['Changed'],
			'LevelsChanged' => $levelsChanged, 'PendingVersions' => $pendingVersions,
			'RecommendedMode' => self::RecommendedMode($places, $levelsChanged, $pendingVersions)];
		Profiling::EndTimer();
		return $result;
	}

	/** Nulo si está todo al día. */
	public static function RecommendedMode(array $places, bool $levelsChanged, int $pendingVersions) : ?string
	{
		if ($levelsChanged || array_sum($places) > 0)
			return PlaceCalculation::MODE_ALL;
		if ($pendingVersions > 0)
			return PlaceCalculation::MODE_PENDING;
		return null;
	}
}
