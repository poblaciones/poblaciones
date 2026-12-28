<?php

namespace helena\services\content\slides;

use helena\db\content\SlideModel;
use minga\framework\Profiling;

/** Los turnos de cada día: se sortean con el primer pedido y son iguales para todas las personas. */
class DailySlides
{
	private SlideModel $model;

	public function __construct()
	{
		$this->model = new SlideModel();
	}

	/** @return array[] filas de content_slide en el orden del día */
	public function ForDate(string $date, int $count) : array
	{
		if (!$this->IsDrawn($this->model->DayEntries($date)))
			$this->Draw($date, $count);
		return $this->model->Day($date);
	}

	private function IsDrawn(array $entries) : bool
	{
		foreach ($entries as $entry)
		{
			if (intval($entry['IsFixed']) === 0)
				return true;
		}
		return false;
	}

	/** Completa el día respetando lo que se haya fijado a mano. */
	private function Draw(string $date, int $count) : void
	{
		Profiling::BeginTimer();
		$fixed = [];
		$takenOwners = [];
		foreach ($this->model->DayEntries($date) as $entry)
		{
			$fixed[intval($entry['DayOrder'])] = intval($entry['SlideId']);
			$takenOwners[] = self::OwnerKey($entry);
		}
		$byOwner = $this->CandidatesByOwner(substr($date, 0, 7), $takenOwners);
		$round = $this->model->CurrentRound();
		$shown = [];
		foreach ($this->model->ShownInRound($round) as $row)
			$shown[] = self::OwnerKey($row);

		$chosen = [];
		$rounds = [];
		$free = max(0, $count - count($fixed));
		foreach (RoundSelector::Pick(array_keys($byOwner), $shown, $round, $free) as $item)
		{
			$slide = $this->SlideOfTurn($byOwner[$item['Owner']]);
			$chosen[] = $slide;
			$rounds[intval($slide['Id'])] = $item['Round'];
		}
		$order = 0;
		foreach (RoundSelector::Interleave($chosen) as $slide)
		{
			while (array_key_exists($order, $fixed))
				$order++;
			$this->model->SaveDayEntry($date, $order, intval($slide['Id']), false, $rounds[intval($slide['Id'])]);
			$order++;
		}
		Profiling::EndTimer();
	}

	private function CandidatesByOwner(string $month, array $takenOwners) : array
	{
		$byOwner = [];
		foreach ($this->model->Candidates($month) as $slide)
		{
			$owner = self::OwnerKey($slide);
			if (!in_array($owner, $takenOwners, true))
				$byOwner[$owner][] = $slide;
		}
		return $byOwner;
	}

	/** La que hace más tiempo que no aparece. En el empate, una con datos antes que la presentación, y
	 *  entre ellas la del indicador más consultado. */
	private function SlideOfTurn(array $slides) : array
	{
		usort($slides, function($first, $second)
		{
			return [(string) $first['LastShown'], $first['Type'] === SlideRecipe::TYPE_PRESENTATION, intval($second['Hits'])]
				<=> [(string) $second['LastShown'], $second['Type'] === SlideRecipe::TYPE_PRESENTATION, intval($first['Hits'])];
		});
		return $slides[0];
	}

	private static function OwnerKey(array $row) : string
	{
		if ($row['WorkId'] !== null)
			return 'w' . $row['WorkId'];
		return 'b' . $row['BoundaryId'];
	}
}
