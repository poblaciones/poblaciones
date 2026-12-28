<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\classes\Session;
use helena\classes\VersionUpdater;
use helena\db\content\SlideModel;
use helena\services\common\BaseService;
use helena\services\content\slides\DailySlides;
use helena\services\content\slides\SlidePhrases;
use helena\services\content\slides\SlideProposer;
use helena\services\content\slides\SlideRecipe;
use helena\services\content\slides\SlideView;
use minga\framework\PublicException;
use minga\framework\Profiling;

/** Revisión de láminas, textos de variables y calendario. */
class StudioSlideService extends BaseService
{
	private const CALENDAR_DAYS = 8;

	private SlideModel $model;

	public function __construct()
	{
		$this->model = new SlideModel();
	}

	public function GetSlides(string $status) : array
	{
		$texts = $this->model->VariableTexts();
		$ret = [];
		foreach ($this->model->ForReview($status) as $row)
			$ret[] = $this->ReviewItem($row, $texts);
		return ['Slides' => $ret, 'Proposed' => $this->model->CountByStatus(SlideModel::PROPOSED),
			'Approved' => $this->model->CountByStatus(SlideModel::APPROVED),
			'Rejected' => $this->model->CountByStatus(SlideModel::REJECTED)];
	}

	private function ReviewItem(array $row, array $texts) : array
	{
		$recipe = json_decode($row['csl_recipe'], true);
		$item = SlideView::Build($row);
		$item['Status'] = $row['csl_status'];
		$item['StatusReason'] = $row['csl_status_reason'];
		$item['Template'] = $row['csl_custom_text'] ?? $recipe['Template'];
		$item['Owner'] = $row['WorkCaption'] ?? $row['BoundaryCaption'];
		$item['VariableId'] = null;
		$item['HasVariableText'] = false;
		if ($row['csl_variable_id'] !== null)
		{
			$item['VariableId'] = intval($row['csl_variable_id']);
			$item['HasVariableText'] = array_key_exists($item['VariableId'], $texts);
		}
		return $item;
	}

	/** Aprobar una lámina retira la anterior que mostraba lo mismo. */
	public function Approve(array $slideIds) : array
	{
		foreach ($slideIds as $slideId)
		{
			$slide = $this->FindOrFail(intval($slideId));
			foreach ($this->SameContent($slide) as $previous)
				$this->model->Delete(intval($previous['csl_id']));
			$this->model->Update(intval($slideId), ['csl_status' => SlideModel::APPROVED, 'csl_status_reason' => null,
				'csl_status_user_id' => Session::GetCurrentUser()->GetUserId()]);
		}
		VersionUpdater::Increment('CONTENT_SLIDES');
		return ['Status' => 'OK'];
	}

	/** Lo que mostraba lo mismo, aunque venga de una cartografía con una edición anterior. */
	private function SameContent(array $slide) : array
	{
		if ($slide['csl_metric_id'] !== null)
			$others = $this->model->OfMetric(intval($slide['csl_metric_id']));
		else if ($slide['csl_work_id'] !== null)
			$others = $this->model->OfWork(intval($slide['csl_work_id']));
		else
			return [];
		$key = $this->KeyOfSlide($slide);
		$ret = [];
		foreach ($others as $other)
		{
			if ($other['csl_id'] !== $slide['csl_id'] && $other['csl_status'] !== SlideModel::REJECTED
				&& $this->KeyOfSlide($other) === $key)
				$ret[] = $other;
		}
		return $ret;
	}

	private function KeyOfSlide(array $slide) : string
	{
		$recipe = json_decode($slide['csl_recipe'], true);
		return SlideRecipe::KeyOf($recipe['Type'], $recipe['Identity']);
	}

	public function Reject(int $slideId, string $reason) : array
	{
		$this->FindOrFail($slideId);
		if (trim($reason) === '')
			throw new PublicException('Debe indicarse el motivo del rechazo.');
		$this->model->Update($slideId, ['csl_status' => SlideModel::REJECTED, 'csl_status_reason' => mb_substr(trim($reason), 0, 255),
			'csl_status_user_id' => Session::GetCurrentUser()->GetUserId()]);
		VersionUpdater::Increment('CONTENT_SLIDES');
		return ['Status' => 'OK'];
	}

	/** La frase corregida conserva las llaves para que las cifras se actualicen solas. */
	public function UpdateText(int $slideId, string $template) : array
	{
		$slide = $this->FindOrFail($slideId);
		$recipe = json_decode($slide['csl_recipe'], true);
		$template = trim($template);
		$custom = null;
		if ($template !== '' && $template !== $recipe['Template'])
		{
			$this->CheckTemplate($template, $recipe);
			$custom = $template;
		}
		$this->model->Update($slideId, ['csl_custom_text' => $custom]);
		VersionUpdater::Increment('CONTENT_SLIDES');
		return ['Status' => 'OK'];
	}

	private function CheckTemplate(string $template, array $recipe) : void
	{
		preg_match_all('/\{([^}]*)\}/u', $template, $keys);
		foreach ($keys[1] as $key)
		{
			if (!array_key_exists($key, $recipe['Slots']))
				throw new PublicException('La lámina no tiene ningún dato llamado {' . $key . '}.');
		}
		preg_match_all('/\d+/', preg_replace('/\{[^}]*\}/u', '', $template), $written);
		preg_match_all('/\d+/', preg_replace('/\{[^}]*\}/u', '', $recipe['Template']), $original);
		if (count(array_diff($written[0], $original[0])) > 0)
			throw new PublicException('Las cifras no se escriben en la frase: se usan las llaves, como {cantidad}.');
		if (mb_strlen(SlidePhrases::Fill($template, $recipe['Slots'])) > SlidePhrases::MAX_PHRASE_LENGTH)
			throw new PublicException('La frase supera los ' . SlidePhrases::MAX_PHRASE_LENGTH . ' caracteres.');
	}

	/** Una lámina escrita a mano sobre una cartografía. */
	public function CreateManual(int $workId, string $text, string $detail) : array
	{
		Profiling::BeginTimer();
		$caption = App::Db()->fetchScalar("SELECT met_title FROM work JOIN metadata ON met_id = wrk_metadata_id
			WHERE wrk_id = ? AND wrk_is_private = 0", [$workId]);
		if ($caption === null || $caption === false)
			throw new PublicException('La cartografía no está publicada.');
		if (trim($text) === '' || mb_strlen(trim($text)) > SlidePhrases::MAX_PHRASE_LENGTH)
			throw new PublicException('La frase es obligatoria y admite hasta ' . SlidePhrases::MAX_PHRASE_LENGTH . ' caracteres.');
		$recipe = new SlideRecipe(SlideRecipe::TYPE_MANUAL, trim($text));
		$recipe->Detail = trim($detail);
		$recipe->Drawing = ['Kind' => 'cover', 'WorkId' => $workId];
		$recipe->Identity = ['Text' => trim($text)];
		$this->model->Insert(['csl_type' => $recipe->Type, 'csl_work_id' => $workId,
			'csl_recipe' => json_encode($recipe->ToArray(), JSON_UNESCAPED_UNICODE), 'csl_recipe_hash' => $recipe->Hash(),
			'csl_text' => $recipe->Text(), 'csl_status' => SlideModel::APPROVED,
			'csl_status_user_id' => Session::GetCurrentUser()->GetUserId()]);
		VersionUpdater::Increment('CONTENT_SLIDES');
		$result = ['Status' => 'OK'];
		Profiling::EndTimer();
		return $result;
	}

	public function GetVariableText(int $variableId) : array
	{
		Profiling::BeginTimer();
		$variable = App::Db()->fetchAssoc("SELECT mvv_caption AS Name, mtr_caption AS MetricName
			FROM variable
			JOIN metric_version_level ON mvl_id = mvv_metric_version_level_id
			JOIN metric_version ON mvr_id = mvl_metric_version_id
			JOIN metric ON mtr_id = mvr_metric_id
			WHERE mvv_id = ?", [$variableId]);
		if (!$variable)
			throw new PublicException('La variable no está publicada.');
		$text = $this->model->VariableTexts()[$variableId] ?? null;
		$isConfirmed = $text !== null;
		if (!$isConfirmed)
			$text = $this->ProposedText($variable);
		$categories = App::Db()->fetchAllColumn("SELECT vvl_caption FROM variable_value_label
			WHERE vvl_variable_id = ? AND vvl_visible = 1 ORDER BY vvl_order, vvl_id", [$variableId]);
		$result = ['MetricName' => $variable['MetricName'], 'VariableName' => $variable['Name'], 'IsConfirmed' => $isConfirmed,
			'Categories' => $categories, 'Text' => $this->TextToClient($text)];
		Profiling::EndTimer();
		return $result;
	}

	private function ProposedText(array $variable) : array
	{
		$name = $variable['Name'];
		if ($name === '')
			$name = $variable['MetricName'];
		$plural = SlidePhrases::Lowercase($name);
		return ['cvx_unit_singular' => '', 'cvx_unit_plural' => $plural, 'cvx_predicate_singular' => '',
			'cvx_predicate_plural' => '', 'cvx_scope' => '', 'cvx_count_is_informative' => 1, 'cvx_is_weighted' => 0,
			'cvx_grouping_labels' => null];
	}

	private function TextToClient(array $text) : array
	{
		$labels = [];
		if ($text['cvx_grouping_labels'] !== null)
			$labels = json_decode($text['cvx_grouping_labels'], true);
		return ['UnitSingular' => $text['cvx_unit_singular'], 'UnitPlural' => $text['cvx_unit_plural'],
			'PredicateSingular' => $text['cvx_predicate_singular'], 'PredicatePlural' => $text['cvx_predicate_plural'],
			'Scope' => $text['cvx_scope'], 'CountIsInformative' => intval($text['cvx_count_is_informative']) === 1,
			'IsWeighted' => intval($text['cvx_is_weighted']) === 1, 'GroupingLabels' => $labels];
	}

	/** Al confirmar cómo se dice una variable, se rehacen las láminas de su cartografía. */
	public function SaveVariableText(int $variableId, array $data) : array
	{
		Profiling::BeginTimer();
		if (trim((string) $data['UnitPlural']) === '')
			throw new PublicException('Falta el nombre en plural de lo medido.');
		$labels = null;
		if (count($data['GroupingLabels']) > 0)
			$labels = json_encode(array_values($data['GroupingLabels']), JSON_UNESCAPED_UNICODE);
		$this->model->SaveVariableText($variableId, [
			'cvx_unit_singular' => trim((string) $data['UnitSingular']), 'cvx_unit_plural' => trim((string) $data['UnitPlural']),
			'cvx_predicate_singular' => trim((string) $data['PredicateSingular']),
			'cvx_predicate_plural' => trim((string) $data['PredicatePlural']), 'cvx_scope' => trim((string) $data['Scope']),
			'cvx_count_is_informative' => intval((bool) $data['CountIsInformative']),
			'cvx_is_weighted' => intval((bool) $data['IsWeighted']), 'cvx_grouping_labels' => $labels]);
		$workId = App::Db()->fetchScalar("SELECT mvr_work_id FROM variable
			JOIN metric_version_level ON mvl_id = mvv_metric_version_level_id
			JOIN metric_version ON mvr_id = mvl_metric_version_id WHERE mvv_id = ?", [$variableId]);
		if ($workId)
			(new SlideProposer())->ProposeForWork(intval($workId));
		$result = ['Status' => 'OK'];
		Profiling::EndTimer();
		return $result;
	}

	/** Lo que hay que recorrer para rehacer todas las propuestas. */
	public function GetProposalTargets() : array
	{
		Profiling::BeginTimer();
		$result = [
			'Works' => App::Db()->fetchAllColumn("SELECT wrk_id FROM work WHERE wrk_is_private = 0 AND wrk_is_indexed = 1 ORDER BY wrk_id"),
			'Boundaries' => App::Db()->fetchAllColumn("SELECT bou_id FROM boundary WHERE bou_is_private = 0 ORDER BY bou_id")];
		Profiling::EndTimer();
		return $result;
	}

	public function Propose(?int $workId, ?int $boundaryId) : array
	{
		$proposer = new SlideProposer();
		if ($workId !== null)
			$proposer->ProposeForWork($workId);
		if ($boundaryId !== null)
			$proposer->ProposeForBoundary($boundaryId);
		return ['Status' => 'OK'];
	}

	public function GetCalendar() : array
	{
		$daily = new DailySlides();
		$days = [];
		for ($offset = 0; $offset < self::CALENDAR_DAYS; $offset++)
		{
			$date = date('Y-m-d', strtotime("+$offset day"));
			// Los días futuros se sortean cuando llegan: aquí solo se ve lo fijado o ya sorteado.
			if ($offset === 0)
				$daily->ForDate($date, App::Settings()->Content()->SlidesPerDay);
			$entries = [];
			foreach ($this->model->Day($date) as $row)
				$entries[] = ['Order' => intval($row['DayOrder']), 'SlideId' => intval($row['csl_id']),
					'Text' => SlideView::Build($row)['Text'], 'IsFixed' => intval($row['IsFixed']) === 1];
			$days[] = ['Date' => $date, 'Entries' => $entries];
		}
		return ['Days' => $days, 'SlidesPerDay' => App::Settings()->Content()->SlidesPerDay];
	}

	public function FixEntry(string $date, int $order, int $slideId) : array
	{
		$this->CheckFutureDate($date);
		$slide = $this->FindOrFail($slideId);
		if ($slide['csl_status'] !== SlideModel::APPROVED)
			throw new PublicException('Solo se puede fijar una lámina aprobada.');
		$this->model->SaveDayEntry($date, $order, $slideId, true, $this->model->CurrentRound());
		VersionUpdater::Increment('CONTENT_SLIDES');
		return ['Status' => 'OK'];
	}

	/** Descarta lo sorteado y lo fijado de un día, para sortearlo de nuevo. */
	public function ClearDay(string $date) : array
	{
		$this->CheckFutureDate($date);
		$this->model->ClearDay($date);
		VersionUpdater::Increment('CONTENT_SLIDES');
		return ['Status' => 'OK'];
	}

	private function CheckFutureDate(string $date) : void
	{
		if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $date) !== 1 || $date < date('Y-m-d'))
			throw new PublicException('La fecha no es válida.');
	}

	private function FindOrFail(int $slideId) : array
	{
		$slide = $this->model->Find($slideId);
		if ($slide === null)
			throw new PublicException('La lámina no existe.');
		return $slide;
	}
}
