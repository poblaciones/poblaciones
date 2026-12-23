<?php

namespace helena\classes\help;

use minga\framework\Str;

/** El nombre corto de un texto, que se usa en las rutas de los artículos y en las anclas de sus secciones: sin tildes, en minúsculas, con letras, números y guiones. */
final class HelpSlug
{
	public function FromText(string $text) : string
	{
		$plain = Str::ToLower(Str::RemoveAccents($text));
		return trim(preg_replace('/[^a-z0-9]+/', '-', $plain), '-');
	}
}
