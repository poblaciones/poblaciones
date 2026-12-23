<?php

namespace helena\classes\help;

/**
 * Para quién se arma la ayuda: el público ve lo publicado; la administración ve también los borradores.
 */
final class HelpAudience
{
	private bool $seesDrafts;

	private function __construct(bool $seesDrafts)
	{
		$this->seesDrafts = $seesDrafts;
	}

	public static function Public() : HelpAudience
	{
		return new HelpAudience(false);
	}

	public static function Administration() : HelpAudience
	{
		return new HelpAudience(true);
	}

	public function SeesDrafts() : bool
	{
		return $this->seesDrafts;
	}
}
