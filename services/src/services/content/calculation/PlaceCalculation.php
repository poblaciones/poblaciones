<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\classes\VersionUpdater;
use helena\db\content\PlaceCalculationModel;
use helena\services\content\ContentInvalidation;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Recálculo de lugares por pasos, para que ningún pedido supere el tiempo del servidor. */
class PlaceCalculation
{
	// Todo: lugares, valores y siluetas. Medida o pendiente: solo valores.
	public const MODE_ALL = 'all';
	public const MODE_MEASURE = 'measure';
	public const MODE_PENDING = 'pending';

	private const STEP_PLACES = 0;
	private const STEP_VALUES = 1;
	private const STEP_FINISH = 2;
	private const STEP_OUTLINES = 3;
	private const STEP_DONE = 4;

	public function Start(string $mode, ?int $measureId) : array
	{
		$this->CheckConfiguration();
		if ($mode === self::MODE_PENDING && PendingCalculations::ArePlacesPending())
			$mode = self::MODE_ALL;
		$state = ContentStateBag::Create();
		$state->Set('mode', $mode);
		$state->Set('measureId', $measureId);
		$state->SetTotalSteps(self::STEP_DONE);
		if ($mode === self::MODE_ALL)
			$state->SetProgressLabel('Registrando lugares');
		else
			$state->SetStep(self::STEP_VALUES, 'Calculando valores');
		return $state->ReturnState(false);
	}

	/** Sin niveles o sin fuentes el cálculo terminaría sin error y sin resultados. */
	private function CheckConfiguration() : void
	{
		$model = new PlaceCalculationModel();
		if (count($model->EnabledLevels()) === 0)
			throw new PublicException('No hay niveles de lugar habilitados. Se cargan con content_datos_iniciales.sql o desde la solapa «Niveles».');
		if (count($model->ConfirmedSources()) === 0)
			throw new PublicException('No hay medidas con fuentes confirmadas. Se cargan con content_datos_iniciales.sql o desde la solapa «Medidas».');
	}

	public function Step(string $key) : array
	{
		$state = ContentStateBag::Load($key);
		switch ($state->Step())
		{
			case self::STEP_PLACES:
				(new PlaceRegistry())->Rebuild();
				$state->NextStep('Calculando valores');
				break;
			case self::STEP_VALUES:
				$this->StepValues($state);
				break;
			case self::STEP_FINISH:
				$this->RefreshStatistics();
				(new PlaceFinisher())->Finish();
				if ($state->Get('mode') === self::MODE_ALL)
					$state->NextStep('Dibujando siluetas');
				else
					$state->SetStep(self::STEP_DONE, 'Listo');
				break;
			case self::STEP_OUTLINES:
				$this->StepOutlines($state);
				break;
			default:
				throw new PublicException('Paso inválido.');
		}
		$done = $state->Step() === self::STEP_DONE;
		if ($done)
		{
			if ($state->Get('mode') === self::MODE_ALL)
				PendingCalculations::ClearPlaces();
			VersionUpdater::Increment('CONTENT_PLACES');
			if ($state->Get('mode') === self::MODE_ALL || intval($state->Get('changed', 0)) > 0)
				ContentInvalidation::ExpireVideographies();
			$state->Set('stepperResult', ['ChangedValues' => intval($state->Get('changed', 0))]);
		}
		return $state->ReturnState($done);
	}

	/** Tras una carga masiva MySQL conserva estadísticas viejas y resuelve las consultas recorriendo toda la tabla. */
	private function RefreshStatistics() : void
	{
		Profiling::BeginTimer();
		App::Db()->fetchAll("ANALYZE TABLE content_place_value");
		Profiling::EndTimer();
	}

	private function StepValues(ContentStateBag $state) : void
	{
		$tasks = $state->Get('tasks', null);
		if ($tasks === null)
		{
			$tasks = $this->ValueTasks($state->Get('mode'), intval($state->Get('measureId')));
			$state->Set('tasks', $tasks);
			$state->SetTotalSlices(count($tasks));
		}
		$position = $state->Slice();
		if ($position < count($tasks))
		{
			$changed = $this->RunValueTask($tasks[$position]);
			$state->Set('changed', intval($state->Get('changed', 0)) + $changed);
			$state->NextSlice();
		}
		if ($state->Slice() >= count($tasks))
		{
			$this->RegisterCalculatedVersions($tasks);
			$state->NextStep('Ordenando lugares');
		}
	}

	private function StepOutlines(ContentStateBag $state) : void
	{
		$calculator = new OutlineCalculator();
		$batches = $state->Get('batches', null);
		if ($batches === null)
		{
			$batches = $calculator->Batches();
			$state->Set('batches', $batches);
			$state->SetTotalSlices(count($batches));
		}
		$position = $state->Slice();
		if ($position < count($batches))
		{
			$calculator->Calculate($batches[$position]);
			$state->NextSlice();
		}
		if ($state->Slice() >= count($batches))
			$state->NextStep('Listo');
	}

	public function ValueTasks(string $mode, int $measureId) : array
	{
		Profiling::BeginTimer();
		$model = new PlaceCalculationModel();
		$sources = $model->ConfirmedSources();
		if ($mode === self::MODE_MEASURE)
			$sources = array_values(array_filter($sources, fn ($source) => intval($source['MeasureId']) === $measureId));
		if ($mode === self::MODE_PENDING)
			$sources = self::PendingSources($sources, $model->CalculatedVersionIds());
		$referenceMeasure = App::Settings()->Content()->ReferenceMeasure;
		$tasks = [];
		foreach (SourceGroups::Build($sources, $referenceMeasure) as $group)
		{
			// Las tareas de referencia quedan primero: las demás medidas se filtran contra ellas.
			$kind = 'other';
			if ($group['MeasureKey'] === $referenceMeasure)
				$kind = 'reference';
			$key = $kind . ' ' . $group['DatasetTable'];
			$tasks[$key]['DatasetTable'] = $group['DatasetTable'];
			$tasks[$key]['Groups'][] = $group;
		}
		$result = array_values($tasks);
		Profiling::EndTimer();
		return $result;
	}

	/** Las que se modificaron y también las que nunca se calcularon. */
	public static function PendingSources(array $sources, array $calculatedVersionIds) : array
	{
		$pending = [];
		foreach ($sources as $source)
		{
			if (!in_array($source['VersionId'], $calculatedVersionIds))
				$pending[] = $source;
		}
		return $pending;
	}

	/** Devuelve cuántos valores cambiaron. */
	public function RunValueTask(array $task) : int
	{
		$levels = (new PlaceCalculationModel())->EnabledLevels();
		return (new ValueCalculator())->Calculate($task['DatasetTable'], $task['Groups'], $levels);
	}

	public function RegisterCalculatedVersions(array $tasks) : void
	{
		Profiling::BeginTimer();
		$versionIds = [];
		foreach ($tasks as $task)
		{
			foreach ($task['Groups'] as $group)
				$versionIds[$group['VersionId']] = true;
		}
		foreach (array_keys($versionIds) as $versionId)
		{
			App::Db()->execute("INSERT INTO content_calculation (cca_kind, cca_metric_version_id, cca_work_id, cca_status, cca_update)
				SELECT 'values', mvr_id, mvr_work_id, 'V', NOW() FROM metric_version WHERE mvr_id = ?
				ON DUPLICATE KEY UPDATE cca_work_id = VALUES(cca_work_id), cca_status = 'V', cca_error = NULL, cca_update = NOW()",
				[$versionId]);
		}
		Profiling::EndTimer();
	}
}
