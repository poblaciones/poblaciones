<?php

namespace helena\classes\help;

use minga\framework\IO;

/**
 * Las lecturas de cada artículo, en un archivo por mes (`<carpeta>/2026-12.json`).
 */
final class HelpReadStats
{
	public const MonthsConsidered = 12;

	private string $folder;

	public function __construct(string $folder)
	{
		$this->folder = rtrim($folder, '/');
	}

	public function Record(string $path, \DateTimeImmutable $now) : void
	{
		IO::EnsureExists($this->folder);
		$file = $this->MonthFile($now, 0);
		$handle = fopen($file, 'c+');
		if ($handle === false)
			throw new \RuntimeException('No se pudo abrir el registro de lecturas de la ayuda: ' . $file);
		flock($handle, LOCK_EX);
		$reads = $this->Decode((string)stream_get_contents($handle), $file);
		if (isset($reads[$path]) == false)
			$reads[$path] = 0;
		$reads[$path]++;
		ftruncate($handle, 0);
		rewind($handle);
		if (fwrite($handle, json_encode($reads, JSON_UNESCAPED_SLASHES)) === false)
			throw new \RuntimeException('No se pudo registrar la lectura de la ayuda: ' . $file);
		flock($handle, LOCK_UN);
		fclose($handle);
	}

	/**
	 * @return array<string, int> Lecturas por artículo de los últimos meses considerados.
	 */
	public function Totals(\DateTimeImmutable $now) : array
	{
		$totals = [];
		for ($back = 0; $back < self::MonthsConsidered; $back++)
		{
			$file = $this->MonthFile($now, $back);
			if (file_exists($file))
			{
				foreach ($this->Decode((string)file_get_contents($file), $file) as $path => $count)
				{
					if (isset($totals[$path]) == false)
						$totals[$path] = 0;
					$totals[$path] += $count;
				}
			}
		}
		return $totals;
	}

	private function MonthFile(\DateTimeImmutable $now, int $monthsBack) : string
	{
		$month = $now->modify('first day of this month')->modify('-' . $monthsBack . ' months');
		return $this->folder . '/' . $month->format('Y-m') . '.json';
	}

	/**
	 * @return array<string, int>
	 */
	private function Decode(string $content, string $file) : array
	{
		if (trim($content) == '')
			return [];
		$reads = json_decode($content, true);
		if (is_array($reads) == false)
			throw new \RuntimeException('El registro de lecturas de la ayuda está dañado: ' . $file);
		return $reads;
	}
}
