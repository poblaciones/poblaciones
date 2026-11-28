<?php

namespace helena\services\annotations;

use helena\classes\annotations\ArithmeticChallenge;
use minga\framework\PhpSession;
use minga\framework\PublicException;

// Verificación anti-robots de quien no inició sesión. Se resuelve una sola vez por sesión de PHP.
// Un proveedor externo reemplaza solo esta clase: el resto usa IsSolved, NewChallenge y Solve.
class CommentCaptcha
{
	private const SOLVED_KEY = 'comment_captcha_solved';
	private const CHALLENGE_KEY = 'comment_captcha_challenge';

	public function IsSolved(): bool
	{
		return PhpSession::GetSessionValue(self::SOLVED_KEY, false) === true;
	}

	public function NewChallenge(): array
	{
		$challenge = ArithmeticChallenge::Random();
		PhpSession::SetSessionValue(self::CHALLENGE_KEY, $challenge->ToArray());
		return ['Solved' => false, 'Question' => $challenge->Question()];
	}

	// Una respuesta incorrecta descarta el desafío: hay que pedir uno nuevo.
	public function Solve($answer): void
	{
		$challenge = ArithmeticChallenge::FromArray(PhpSession::GetSessionValue(self::CHALLENGE_KEY, null));
		if ($challenge === null)
			throw new PublicException('La verificación venció. Solicite una nueva.');
		PhpSession::SetSessionValue(self::CHALLENGE_KEY, null);
		if ($challenge->Accepts($answer) == false)
			throw new PublicException('La respuesta de la verificación no es correcta.');
		PhpSession::SetSessionValue(self::SOLVED_KEY, true);
	}
}
