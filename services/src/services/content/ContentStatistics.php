<?php

namespace helena\services\content;

use helena\classes\Paths;
use minga\framework\IO;

/** Registro mensual de uso del sitio: un archivo por tipo de suceso, con un JSON por línea.
 *  No se guardan datos de la persona. */
class ContentStatistics
{
	private const MONTH_PATTERN = '/^\d{4}-\d{2}$/D';

	public static function Append(string $type, array $values, ?string $month = null) : void
	{
		$folder = self::Folder(self::MonthOrCurrent($month));
		IO::EnsureExists($folder);
		IO::AppendLine($folder . '/' . $type . '.txt', json_encode($values, JSON_UNESCAPED_UNICODE));
	}

	public static function Read(string $month, string $type) : array
	{
		$file = self::Folder($month) . '/' . $type . '.txt';
		if (!file_exists($file))
			return [];
		$ret = [];
		foreach (IO::ReadAllLines($file) as $line)
		{
			if ($line !== '')
				$ret[] = json_decode($line, true, 8, JSON_THROW_ON_ERROR);
		}
		return $ret;
	}

	public static function Months() : array
	{
		$root = Paths::GetStatisticsPath() . '/content';
		if (!is_dir($root))
			return [];
		$months = [];
		foreach (IO::GetDirectories($root) as $folder)
		{
			if (self::IsMonth(basename($folder)))
				$months[] = basename($folder);
		}
		return $months;
	}

	public static function IsMonth(string $month) : bool
	{
		return preg_match(self::MONTH_PATTERN, $month) === 1;
	}

	private static function MonthOrCurrent(?string $month) : string
	{
		if ($month === null)
			return date('Y-m');
		return $month;
	}

	private static function Folder(string $month) : string
	{
		return Paths::GetStatisticsPath() . '/content/' . $month;
	}
}
