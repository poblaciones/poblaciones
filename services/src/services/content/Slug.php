<?php

namespace helena\services\content;

use minga\framework\Str;

class Slug
{
	public static function FromCaption(string $caption, int $maxLength = 100) : string
	{
		$text = strtolower(Str::RemoveAccents($caption));
		$text = trim(preg_replace('/[^a-z0-9]+/', '-', $text), '-');
		return rtrim(substr($text, 0, $maxLength), '-');
	}
}
