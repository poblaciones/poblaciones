<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use minga\framework\PublicException;

/** Ediciones de los lugares (content_edition). */
class EditionRegistry
{
	/**
	 * Devuelve el id de la edición, y la crea si falta. La fecha creada es el 1 de julio del año
	 * del rótulo: se corrige desde «studio» cuando importa para las tasas anuales.
	 */
	public static function Require(string $edition) : int
	{
		$id = App::Db()->fetchScalarIntNullable("SELECT ced_id FROM content_edition WHERE ced_edition = ?", [$edition]);
		if ($id !== null)
			return $id;
		if (preg_match('/(19|20)\d\d/', $edition, $matches) !== 1)
			throw new PublicException('Cargue en «Lugares > Ediciones» la edición «' . $edition . '»: no se puede deducir su fecha.');
		App::Db()->execute("INSERT INTO content_edition (ced_edition, ced_caption, ced_date) VALUES (?, ?, ?)",
			[$edition, $edition, $matches[0] . '-07-01']);
		return App::Db()->lastInsertId();
	}
}
