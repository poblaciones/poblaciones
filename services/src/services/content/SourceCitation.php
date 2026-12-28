<?php

namespace helena\services\content;

/** La cita de una fuente: «Autor (año de publicación). Nombre». Lo que falte en los metadatos se omite. */
class SourceCitation
{
	public static function Build(?string $authors, ?string $publicationDate, string $title) : string
	{
		$heading = rtrim(trim((string) $authors), '. ');
		$year = self::Year($publicationDate);
		$title = rtrim(trim($title), '. ');
		// Sin autor, el nombre ocupa su lugar y el año va detrás.
		if ($heading === '')
		{
			if ($year === null)
				return $title;
			return $title . ' (' . $year . ')';
		}
		if ($year !== null)
			$heading .= ' (' . $year . ')';
		return $heading . '. ' . $title;
	}

	private static function Year(?string $date) : ?string
	{
		if (preg_match('/\b(19|20)\d{2}\b/', (string) $date, $match) !== 1)
			return null;
		return $match[0];
	}
}
