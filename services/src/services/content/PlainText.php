<?php

namespace helena\services\content;

class PlainText
{
	/** La conexión a la base usa utf8 de tres bytes: los emojis y demás caracteres mayores se descartan. */
	public static function Clean(string $text) : string
	{
		return trim(preg_replace('/[\x{10000}-\x{10FFFF}]/u', '', $text));
	}
}
