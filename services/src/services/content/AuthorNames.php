<?php

namespace helena\services\content;

/** La autoría de los metadatos es un texto: los nombres se separan por coma, punto y coma o «y». */
class AuthorNames
{
	public static function Split(?string $authors) : array
	{
		$names = [];
		foreach (preg_split('/\s*(?:[,;]|\s(?:y|e|and)\s)\s*/u', (string) $authors) as $name)
		{
			$name = trim($name, " .\t\r\n");
			if ($name !== '' && Slug::FromCaption($name) !== '')
				$names[] = $name;
		}
		return $names;
	}

	/** Enlaces a las páginas de cada autor. */
	public static function Links(?string $authors) : array
	{
		$links = [];
		foreach (self::Split($authors) as $name)
			$links[] = ['Caption' => $name, 'Slug' => Slug::FromCaption($name)];
		return $links;
	}
}
