<?php

namespace helena\classes\help;

/** Ordena las fichas por clics sobre exposiciones, con créditos iniciales que favorecen el orden editorial. */
final class HelpCardRanking
{
	/**
	 * Las fichas que se ven de entrada; las demás aparecen con «Ver más».
	 */
	public const VisibleCount = 6;
	/**
	 * Las primeras fichas del orden editorial, que arrancan con ventaja.
	 */
	public const FavoredCount = 9;
	private const CreditExposures = 50;
	private const FavoredFirstRate = 0.40;
	private const FavoredRateStep = 0.02;
	private const UnfavoredRate = 0.10;

	/** @param array<int, array{key: string}> $cards En el orden editorial, que rige los empates. */
	public function Order(array $cards, array $totals) : array
	{
		$scored = [];
		foreach (array_values($cards) as $position => $card)
		{
			$scored[] = ['position' => $position, 'score' => $this->Score($position, $totals[$card['key']] ?? null), 'card' => $card];
		}
		usort($scored, fn(array $first, array $second) => [$second['score'], $first['position']] <=> [$first['score'], $second['position']]);
		return array_column($scored, 'card');
	}

	/**
	 * @param array{exposures: int, clicks: int}|null $figures
	 */
	private function Score(int $position, ?array $figures) : float
	{
		$exposures = 0;
		$clicks = 0;
		if ($figures !== null)
		{
			$exposures = $figures['exposures'];
			$clicks = $figures['clicks'];
		}
		$creditClicks = self::CreditExposures * $this->CreditRate($position);
		return ($creditClicks + $clicks) / (self::CreditExposures + $exposures);
	}

	private function CreditRate(int $position) : float
	{
		if ($position < self::FavoredCount)
			return self::FavoredFirstRate - self::FavoredRateStep * $position;
		return self::UnfavoredRate;
	}
}
