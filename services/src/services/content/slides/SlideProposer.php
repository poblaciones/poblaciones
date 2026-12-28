<?php

namespace helena\services\content\slides;

use helena\classes\App;
use helena\classes\VersionUpdater;
use helena\db\content\SlideModel;
use minga\framework\Profiling;

/** Rehace las recetas de una cartografía y decide cuáles quedan aprobadas y cuáles propuestas. */
class SlideProposer
{
	private SlideModel $model;

	public function __construct()
	{
		$this->model = new SlideModel();
	}

	public function ProposeForWork(int $workId) : void
	{
		Profiling::BeginTimer();
		$presentation = PresentationRecipes::ForWork($workId);
		// Lo que no está indexado no se muestra: se conserva lo revisado para cuando vuelva.
		if ($presentation !== null)
		{
			$recipes = [$presentation];
			$evaluated = [];
			$generator = new SlideGenerator(App::Settings()->Content()->CountryName);
			foreach ((new IndicatorFactsReader())->ForWork($workId) as $variables)
			{
				$recipes = array_merge($recipes, $generator->ForMetric($variables));
				$evaluated[$variables[0]->MetricId] = true;
			}
			$this->Apply($recipes, $this->model->OfWork($workId), ['csl_work_id' => $workId], $evaluated);
			VersionUpdater::Increment('CONTENT_SLIDES');
		}
		Profiling::EndTimer();
	}

	public function ProposeForBoundary(int $boundaryId) : void
	{
		$presentation = PresentationRecipes::ForBoundary($boundaryId);
		if ($presentation === null)
			return;
		$this->Apply([$presentation], $this->model->OfBoundary($boundaryId), ['csl_boundary_id' => $boundaryId], []);
		VersionUpdater::Increment('CONTENT_SLIDES');
	}

	/**
	 * @param SlideRecipe[] $recipes
	 * @param array $evaluated indicadores que se volvieron a leer, como claves
	 */
	private function Apply(array $recipes, array $existing, array $owner, array $evaluated) : void
	{
		$keys = [];
		foreach ($recipes as $recipe)
		{
			$key = $recipe->IdentityKey();
			$keys[$key] = true;
			$this->ApplyRecipe($recipe, $this->WithKey($existing, $key), $owner);
		}
		foreach ($existing as $slide)
		{
			if ($this->IsObsolete($slide, $keys, $evaluated))
				$this->model->Delete(intval($slide['csl_id']));
		}
	}

	private function ApplyRecipe(SlideRecipe $recipe, array $sameKey, array $owner) : void
	{
		foreach ($sameKey as $slide)
		{
			if ($slide['csl_recipe_hash'] === $recipe->Hash())
			{
				// Solo cambiaron las cifras: la revisión sigue valiendo.
				$this->model->Update(intval($slide['csl_id']), $this->Figures($recipe));
				return;
			}
		}
		foreach ($sameKey as $slide)
		{
			// Un rechazo se conserva aunque cambie la edición.
			if ($slide['csl_status'] === SlideModel::REJECTED)
				return;
		}
		foreach ($sameKey as $slide)
		{
			if ($slide['csl_status'] === SlideModel::PROPOSED)
				$this->model->Delete(intval($slide['csl_id']));
		}
		$status = SlideModel::PROPOSED;
		// La presentación usa texto que ya es público.
		if ($recipe->Type === SlideRecipe::TYPE_PRESENTATION)
			$status = SlideModel::APPROVED;
		$values = array_merge($this->Figures($recipe), $owner, $recipe->Source,
			['csl_type' => $recipe->Type, 'csl_recipe_hash' => $recipe->Hash(), 'csl_status' => $status,
				'csl_status_reason' => $recipe->Warning()]);
		$this->model->Insert($values);
	}

	private function Figures(SlideRecipe $recipe) : array
	{
		return ['csl_recipe' => json_encode($recipe->ToArray(), JSON_UNESCAPED_UNICODE),
			'csl_text' => mb_substr($recipe->Text(), 0, 200)];
	}

	private function WithKey(array $slides, string $key) : array
	{
		$ret = [];
		foreach ($slides as $slide)
		{
			if ($this->KeyOfSlide($slide) === $key)
				$ret[] = $slide;
		}
		return $ret;
	}

	private function KeyOfSlide(array $slide) : string
	{
		$recipe = json_decode($slide['csl_recipe'], true);
		return SlideRecipe::KeyOf($recipe['Type'], $recipe['Identity']);
	}

	/** Sale lo que ya no se puede rehacer. La lámina anterior a una propuesta nueva, o la de una edición
	 *  superada, se sigue mostrando mientras sus datos existan. Los rechazos y las hechas a mano se conservan. */
	private function IsObsolete(array $slide, array $keys, array $evaluated) : bool
	{
		if ($slide['csl_type'] === SlideRecipe::TYPE_MANUAL || $slide['csl_status'] === SlideModel::REJECTED)
			return false;
		if ($slide['csl_metric_version_id'] !== null && !$this->VersionExists(intval($slide['csl_metric_version_id'])))
			return true;
		if (array_key_exists($this->KeyOfSlide($slide), $keys))
			return false;
		return $slide['csl_metric_id'] === null || array_key_exists(intval($slide['csl_metric_id']), $evaluated);
	}

	private function VersionExists(int $versionId) : bool
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalar("SELECT COUNT(*) FROM metric_version WHERE mvr_id = ?", [$versionId]) > 0;
		Profiling::EndTimer();
		return $result;
	}
}
