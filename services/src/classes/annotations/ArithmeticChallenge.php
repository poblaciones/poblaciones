<?php

namespace helena\classes\annotations;

// Verificación anti-robots propia, sin proveedor externo: una suma de dos números pequeños.
// El proveedor definitivo queda a decidir; este es el punto de reemplazo (ver CommentCaptcha).
class ArithmeticChallenge
{
	private int $left;
	private int $right;

	public function __construct(int $left, int $right)
	{
		$this->left = $left;
		$this->right = $right;
	}

	public static function Random(): ArithmeticChallenge
	{
		return new ArithmeticChallenge(random_int(2, 9), random_int(2, 9));
	}

	public function Question(): string
	{
		return '¿Cuánto es ' . $this->left . ' + ' . $this->right . '?';
	}

	public function Accepts($answer): bool
	{
		if (is_int($answer) == false && (is_string($answer) == false || preg_match('/^\s*\d{1,3}\s*$/', $answer) !== 1))
			return false;
		return intval($answer) === $this->left + $this->right;
	}

	public function ToArray(): array
	{
		return ['left' => $this->left, 'right' => $this->right];
	}

	public static function FromArray($stored): ?ArithmeticChallenge
	{
		if (is_array($stored) == false || isset($stored['left']) == false || isset($stored['right']) == false)
			return null;
		return new ArithmeticChallenge(intval($stored['left']), intval($stored['right']));
	}
}
