<?php

namespace helena\classes\annotations;

use minga\framework\PublicException;

// Reglas de los bloques de un comentario: cada bloque es una intervención dentro del mismo comentario.
class AnnotationBlockRules
{
	public const MAX_TEXT = 4000;

	// Texto de un bloque agregado o modificado. El bloque inicial, que viaja con el alta del comentario, puede quedar vacío.
	public static function ReadText($raw): string
	{
		if (is_string($raw) == false)
			throw new PublicException('El texto no es válido.');
		$text = trim($raw);
		if ($text === '')
			throw new PublicException('El texto es obligatorio.');
		if (mb_strlen($text) > self::MAX_TEXT)
			throw new PublicException('El texto supera los ' . self::MAX_TEXT . ' caracteres.');
		return $text;
	}

	// Quien edita la lista agrega bloques; cada persona modifica solo los que escribió.
	public static function CheckCanEdit(bool $isAuthor): void
	{
		if ($isAuthor == false)
			throw new PublicException('Solo puede modificar lo que escribió.');
	}

	// Quien edita la lista elimina también bloques ajenos, pero el comentario conserva siempre uno.
	public static function CheckCanRemove(int $blockCount): void
	{
		if ($blockCount <= 1)
			throw new PublicException('El comentario debe conservar al menos un bloque. Para quitarlo, elimine el comentario.');
	}
}
