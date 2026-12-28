<?php

namespace helena\services\content\slides;

/** Arma la lámina de cada tipo para una variable, o null si la variable no la admite. */
class SlideBuilder
{
	private const MIN_NAMES = 8;
	private const MAX_NAMES = 25;
	private const MIN_TERRITORY_POINTS = 500;
	private const PERCENT_SCALE = 100.0;

	private string $countryName;

	public function __construct(string $countryName)
	{
		$this->countryName = $countryName;
	}

	public function Question(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->IsNormalized || $facts->IsCategorical || $facts->DatasetType !== IndicatorFacts::DATASET_AREAS
			|| $facts->Base <= 0 || count($facts->Regions) === 0)
			return null;
		$recipe = $this->Recipe(SlideRecipe::TYPE_QUESTION, '¿Quiere conocer sobre {tema} en {lugar}?', $facts, []);
		$recipe->Slots = ['tema' => SlidePhrases::Lowercase($facts->MetricName), 'lugar' => $this->countryName];
		$rows = [];
		foreach ($facts->Regions as $region)
		{
			$value = null;
			// Regla I: sin registros no hay valor; no se lee como cero.
			if ($region['Value'] !== null && $region['Base'] > 0)
				$value = $region['Value'] * $facts->Scale / $region['Base'];
			$rows[] = ['Id' => $region['Id'], 'Caption' => $region['Caption'], 'Value' => $value];
		}
		$recipe->Drawing = ['Kind' => 'regions', 'Rows' => $rows, 'Total' => $facts->Value * $facts->Scale / $facts->Base,
			'Scale' => $facts->Scale, 'Decimals' => $facts->Decimals];
		return $recipe;
	}

	public function Share(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText())
			return null;
		if ($facts->IsCategorical)
			return $this->ShareOfCategory($facts);
		$isProportion = $facts->Scale === self::PERCENT_SCALE || $facts->Scale === 1.0;
		if (!$facts->IsNormalized || !$isProportion || $facts->Base <= 0)
			return null;
		return $this->ShareRecipe($facts, $facts->Value, $facts->Base, []);
	}

	private function ShareOfCategory(IndicatorFacts $facts) : ?SlideRecipe
	{
		// Regla A: si el recuento no informa, tampoco informa la proporción de cada categoría.
		if (!$facts->CountIsInformative())
			return null;
		$categories = SlideRules::WithoutGrouping($facts->Categories, $facts->GroupingLabels());
		// Con años o décadas corresponde la lámina por períodos.
		if (count($categories) < 2 || SlideRules::HasRepeatedCaptions($categories)
			|| SlideRules::HasDominantCategory($categories) || PeriodCategories::Parse($categories) !== null)
			return null;
		$largest = SlideRules::Largest($categories);
		return $this->ShareRecipe($facts, $largest['Value'], SlideRules::Total($categories), ['Category' => $largest['Caption']]);
	}

	private function ShareRecipe(IndicatorFacts $facts, float $amount, float $base, array $identity) : ?SlideRecipe
	{
		$ratio = $amount / $base;
		if ($ratio <= 0 || $ratio > 0.95)
			return null;
		$oneIn = SlidePhrases::OneIn($ratio);
		if ($oneIn === null)
		{
			$recipe = $this->Recipe(SlideRecipe::TYPE_SHARE, 'El {p} % de {artículo} {unidades} {predicado}', $facts, $identity);
			$recipe->Slots = ['p' => SlidePhrases::Percent($ratio), 'artículo' => SlidePhrases::Article($facts->UnitPlural()),
				'unidades' => $facts->UnitPlural(), 'predicado' => $this->Predicate($facts, false, $identity)];
			$recipe->Drawing = ['Kind' => 'bar', 'Ratio' => $ratio];
		}
		else
		{
			[$k, $n] = $oneIn;
			$head = '1';
			if ($k > 1)
				$head = '{k}';
			$recipe = $this->Recipe(SlideRecipe::TYPE_SHARE, $head . ' de cada {N} {unidades} {predicado}', $facts, $identity);
			$recipe->Slots = ['k' => strval($k), 'N' => strval($n), 'unidades' => $facts->UnitPlural(),
				'predicado' => $this->Predicate($facts, $k > 1, $identity)];
			$recipe->Drawing = ['Kind' => 'figures', 'Count' => $n, 'Highlighted' => $k];
		}
		$recipe->Detail = $this->AmountOverBase($facts, $amount, $base);
		return $recipe;
	}

	private function Predicate(IndicatorFacts $facts, bool $isPlural, array $identity) : string
	{
		$column = 'cvx_predicate_singular';
		if ($isPlural)
			$column = 'cvx_predicate_plural';
		$predicate = trim((string) $facts->Text[$column]);
		if ($predicate === '' && array_key_exists('Category', $identity))
			$predicate = 'corresponden a «' . $identity['Category'] . '»';
		return $predicate;
	}

	/** Regla E: una cantidad ponderada no se escribe como si fueran personas. */
	private function AmountOverBase(IndicatorFacts $facts, float $amount, float $base) : string
	{
		if ($facts->IsWeighted())
			return trim(SlidePhrases::Fill('Estimación ponderada. {alcance}', ['alcance' => $facts->Scope()]));
		return trim(SlidePhrases::Fill('{cantidad} {unidades} sobre {base}. {alcance}', [
			'cantidad' => SlidePhrases::Number($amount), 'unidades' => $facts->UnitPlural(),
			'base' => SlidePhrases::Number($base), 'alcance' => $facts->Scope()]));
	}

	public function Periods(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText() || !$facts->IsCategorical || !$facts->CountIsInformative())
			return null;
		$periods = PeriodCategories::Parse($facts->Categories);
		if ($periods === null)
			return null;
		$majority = PeriodCategories::MajoritySince($periods);
		if ($majority['Total'] <= 0)
			return null;
		$captions = [];
		foreach ($periods as $period)
			$captions[] = $period['Caption'];
		$recipe = $this->Recipe(SlideRecipe::TYPE_PERIODS, 'El {p} % de {artículo} {unidades} {predicado} desde {año}',
			$facts, ['Categories' => $captions]);
		$recipe->Slots = ['p' => SlidePhrases::Percent($majority['Amount'] / $majority['Total']),
			'artículo' => SlidePhrases::Article($facts->UnitPlural()), 'unidades' => $facts->UnitPlural(),
			'predicado' => $this->Predicate($facts, false, []), 'año' => strval($majority['Year'])];
		$recipe->Detail = $this->AmountOverBase($facts, $majority['Amount'], $majority['Total']);
		$recipe->Drawing = ['Kind' => 'columns', 'Columns' => $periods, 'Since' => $majority['Year'],
			'IsLastIncomplete' => PeriodCategories::IsLastIncomplete($periods, $facts->Edition)];
		return $recipe;
	}

	public function Names(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText() || !$facts->IsCategorical || $facts->CountIsInformative())
			return null;
		$categories = SlideRules::WithoutGrouping($facts->Categories, $facts->GroupingLabels());
		$count = count($categories);
		if ($count < self::MIN_NAMES || $count > self::MAX_NAMES || SlideRules::HasRepeatedCaptions($categories))
			return null;
		$names = [];
		foreach ($categories as $category)
			$names[] = ['Caption' => $category['Caption'], 'Color' => $category['Color']];
		$recipe = $this->Recipe(SlideRecipe::TYPE_NAMES, 'El mapa reúne {cantidad} {unidades}', $facts, ['Names' => $count]);
		$recipe->Slots = ['cantidad' => SlidePhrases::Number($count), 'unidades' => $facts->UnitPlural()];
		$recipe->Detail = $facts->Scope();
		$recipe->Drawing = ['Kind' => 'names', 'Names' => $names];
		return $recipe;
	}

	public function Bands(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText() || $facts->IsCategorical || $facts->IsNormalized || $facts->IsWeighted())
			return null;
		$bands = BandVariables::Find($facts);
		if ($bands === null)
			return null;
		$captions = [];
		foreach ($bands as $band)
			$captions[] = $band['Caption'];
		$recipe = $this->Recipe(SlideRecipe::TYPE_BANDS, 'En {año} hubo {cantidad} {unidades} {alcance}', $facts, []);
		$recipe->Identity = ['MetricId' => $facts->MetricId, 'Bands' => $captions];
		$recipe->Slots = ['año' => $facts->Edition, 'cantidad' => SlidePhrases::Number(SlideRules::Total($bands)),
			'unidades' => $facts->UnitPlural(), 'alcance' => $facts->Scope()];
		if ($bands[0]['Hours'] !== null)
			$recipe->Detail = 'Las barras comparan el promedio por hora de cada franja.';
		$recipe->Drawing = ['Kind' => 'bands', 'Bands' => $bands];
		return $recipe;
	}

	public function Change(IndicatorFacts $facts) : ?SlideRecipe
	{
		$previous = $facts->Previous;
		if (!$facts->HasText() || $previous === null || !$previous['IsComparable'] || $facts->IsCategorical
			|| $facts->IsNormalized || $facts->IsWeighted() || SlideRules::IsRegistryGrowth($facts))
			return null;
		$recipe = $this->Recipe(SlideRecipe::TYPE_CHANGE,
			'{cantidad} {unidades} en {año}; habían sido {anterior} en {año_anterior}', $facts, []);
		$recipe->Edition = $previous['Edition'] . '-' . $facts->Edition;
		$recipe->Slots = ['cantidad' => SlidePhrases::Number($facts->Value), 'unidades' => $facts->UnitPlural(),
			'año' => $facts->Edition, 'anterior' => SlidePhrases::Number($previous['Value']), 'año_anterior' => $previous['Edition']];
		$recipe->Detail = $facts->Scope();
		$recipe->Drawing = ['Kind' => 'pair', 'Values' => [
			['Caption' => $previous['Edition'], 'Value' => $previous['Value']],
			['Caption' => $facts->Edition, 'Value' => $facts->Value]]];
		return $recipe;
	}

	public function Territory(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText() || $facts->Territory === null || $facts->Territory['Count'] <= self::MIN_TERRITORY_POINTS)
			return null;
		$recipe = $this->Recipe(SlideRecipe::TYPE_TERRITORY, '{ciudad}, dibujada por {unidades}', $facts,
			['City' => $facts->Territory['Caption']]);
		$recipe->Slots = ['ciudad' => $facts->Territory['Caption'], 'unidades' => $facts->UnitPlural()];
		$recipe->Detail = 'Cada punto es un registro de la cartografía.';
		$recipe->Drawing = ['Kind' => 'points', 'Points' => $facts->Territory['Points']];
		return $recipe;
	}

	public function Amount(IndicatorFacts $facts) : ?SlideRecipe
	{
		if (!$facts->HasText() || $facts->IsCategorical || $facts->IsNormalized || $facts->IsWeighted() || $facts->Value <= 0)
			return null;
		// Regla A: hay registros que no se pueden contar (una zona por categoría, por ejemplo).
		if ($facts->DatasetType !== IndicatorFacts::DATASET_AREAS && !$facts->CountIsInformative())
			return null;
		$recipe = $this->Recipe(SlideRecipe::TYPE_AMOUNT, 'En {país} hay {cantidad} {unidades}', $facts, []);
		$recipe->Slots = ['país' => $this->countryName, 'cantidad' => SlidePhrases::Number($facts->Value),
			'unidades' => $facts->UnitPlural()];
		$recipe->Drawing = FigureScale::Drawing($facts);
		$recipe->Detail = trim($facts->Scope() . ' ' . FigureScale::Legend($recipe->Drawing, $facts->UnitPlural()));
		return $recipe;
	}

	private function Recipe(string $type, string $template, IndicatorFacts $facts, array $identity) : SlideRecipe
	{
		$recipe = new SlideRecipe($type, $template);
		$recipe->Identity = array_merge(['MetricId' => $facts->MetricId, 'Variable' => $facts->VariableName], $identity);
		$recipe->Edition = $facts->Edition;
		$recipe->Source = ['csl_metric_id' => $facts->MetricId, 'csl_metric_version_id' => $facts->VersionId,
			'csl_metric_version_level_id' => $facts->LevelId, 'csl_variable_id' => $facts->VariableId];
		return $recipe;
	}
}
