<?php

namespace helena\services\content\slides;

use helena\classes\App;
use helena\db\content\SlideModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Las láminas del inicio. */
class SlideService extends BaseService
{
	/** Con $isNextDay se adelanta la selección del día siguiente («ver otras»). */
	public function GetDaySlides(bool $isNextDay) : array
	{
		Profiling::BeginTimer();
		$time = time();
		if ($isNextDay)
			$time = strtotime('+1 day');
		$rows = (new DailySlides())->ForDate(date('Y-m-d', $time), App::Settings()->Content()->SlidesPerDay);
		$slides = [];
		foreach ($rows as $row)
			$slides[] = SlideView::Build($row);
		$ret = ['Slides' => $slides, 'Questions' => $this->QuestionTopics()];
		Profiling::EndTimer();
		return $ret;
	}

	/** Los temas entre los que se puede elegir en una lámina de pregunta. */
	private function QuestionTopics() : array
	{
		$ret = [];
		foreach ((new SlideModel())->ApprovedQuestions() as $row)
		{
			$recipe = json_decode($row['csl_recipe'], true);
			$topic = $recipe['Slots']['tema'];
			$ret[$topic] = ['Id' => intval($row['csl_id']), 'Caption' => $topic];
		}
		return array_values($ret);
	}

	public function GetSlide(int $slideId) : array
	{
		$model = new SlideModel();
		$row = $model->Find($slideId);
		if ($row === null || $row['csl_status'] !== SlideModel::APPROVED || !$model->IsShowable($slideId))
			throw new PublicException('La lámina no está disponible.');
		return SlideView::Build($row);
	}
}
