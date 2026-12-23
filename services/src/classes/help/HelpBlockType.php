<?php

namespace helena\classes\help;

/**
 * Los tipos de bloque de un artículo de la ayuda. `note` y `warning` son también el nombre del bloque «:::» en el archivo.
 */
final class HelpBlockType
{
	public const Text = 'text';
	public const Image = 'image';
	public const Note = 'note';
	public const Warning = 'warning';

	/**
	 * @return string[]
	 */
	public static function GetAll() : array
	{
		return [self::Text, self::Image, self::Note, self::Warning];
	}

	public static function IsNotice(string $type) : bool
	{
		return $type == self::Note || $type == self::Warning;
	}
}
