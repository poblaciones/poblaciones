<?php

namespace helena\classes\help;

/** Fechas de la ayuda, como AAAA-MM-DD. */
final class HelpDate
{
	private const Months = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'];

	public static function IsValid(string $date) : bool
	{
		if (preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $date, $parts) !== 1)
			return false;
		return checkdate((int)$parts[2], (int)$parts[3], (int)$parts[1]);
	}

	public static function Today(\DateTimeImmutable $now) : string
	{
		return $now->format('Y-m-d');
	}

	/**
	 * «31 de octubre de 2026»; una fecha inválida se devuelve como está.
	 */
	public static function Long(string $date) : string
	{
		if (self::IsValid($date) == false)
			return $date;
		$parts = explode('-', $date);
		return (int)$parts[2] . ' de ' . self::Months[(int)$parts[1] - 1] . ' de ' . $parts[0];
	}

	/**
	 * «31/10/2026»; una fecha inválida se devuelve como está.
	 */
	public static function Short(string $date) : string
	{
		if (self::IsValid($date) == false)
			return $date;
		$parts = explode('-', $date);
		return $parts[2] . '/' . $parts[1] . '/' . $parts[0];
	}

	public static function DaysSince(string $date, \DateTimeImmutable $now) : int
	{
		if (self::IsValid($date) == false)
			return 0;
		$from = new \DateTimeImmutable($date . ' 00:00:00', $now->getTimezone());
		$today = new \DateTimeImmutable($now->format('Y-m-d') . ' 00:00:00', $now->getTimezone());
		return (int)$from->diff($today)->format('%r%a');
	}
}
