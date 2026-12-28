<?php

namespace helena\services\content\slides;

/** Elige, para un indicador, hasta tres láminas entre las que admiten sus variables. */
class SlideGenerator
{
	public const MAX_PER_METRIC = 3;

	/** De la más informativa a la más genérica. */
	private const TYPE_PRIORITY = ['Question', 'Share', 'Periods', 'Names', 'Bands', 'Change', 'Territory', 'Amount'];

	private SlideBuilder $builder;

	public function __construct(string $countryName)
	{
		$this->builder = new SlideBuilder($countryName);
	}

	/**
	 * @param IndicatorFacts[] $variables variables de un mismo indicador, la principal primero
	 * @return SlideRecipe[]
	 */
	public function ForMetric(array $variables) : array
	{
		$recipes = [];
		$identities = [];
		foreach (self::TYPE_PRIORITY as $type)
		{
			foreach ($variables as $facts)
			{
				$recipe = $this->builder->$type($facts);
				if ($recipe !== null && !array_key_exists($recipe->IdentityKey(), $identities)
					&& count($recipes) < self::MAX_PER_METRIC && !$this->HasType($recipes, $recipe->Type))
				{
					$identities[$recipe->IdentityKey()] = true;
					$recipes[] = $recipe;
				}
			}
		}
		return $recipes;
	}

	private function HasType(array $recipes, string $type) : bool
	{
		foreach ($recipes as $recipe)
		{
			if ($recipe->Type === $type)
				return true;
		}
		return false;
	}
}
