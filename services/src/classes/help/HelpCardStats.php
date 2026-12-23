<?php

namespace helena\classes\help;

use minga\framework\IO;

/** Exposiciones y clics de las fichas: un archivo por mes; para ordenar se suman los últimos seis. */
final class HelpCardStats
{
	public const MonthsConsidered = 6;
	private const FileName = 'cards.json';

	private string $folder;

	/**
	 * @param string $folder La carpeta de las fichas en el almacenamiento.
	 */
	public function __construct(string $folder)
	{
		$this->folder = rtrim($folder, '/');
	}

	/**
	 * @param string[] $keys
	 */
	public function RecordExposures(array $keys, \DateTimeImmutable $now) : void
	{
		$this->Add($keys, 'exposures', $now);
	}

	public function RecordClick(string $key, \DateTimeImmutable $now) : void
	{
		$this->Add([$key], 'clicks', $now);
	}

	/**
	 * @return array<string, array{exposures: int, clicks: int}> Por ficha, de los últimos meses considerados.
	 */
	public function Totals(\DateTimeImmutable $now) : array
	{
		$totals = [];
		for ($back = 0; $back < self::MonthsConsidered; $back++)
		{
			foreach ($this->ReadMonth($this->MonthFile($now, $back)) as $key => $figures)
			{
				if (isset($totals[$key]) == false)
					$totals[$key] = ['exposures' => 0, 'clicks' => 0];
				$totals[$key]['exposures'] += $figures['exposures'];
				$totals[$key]['clicks'] += $figures['clicks'];
			}
		}
		return $totals;
	}

	private function MonthFile(\DateTimeImmutable $now, int $monthsBack) : string
	{
		$month = $now->modify('first day of this month')->modify('-' . $monthsBack . ' months');
		return $this->folder . '/' . $month->format('Y-m') . '/' . self::FileName;
	}

	/**
	 * @return array<string, array{exposures: int, clicks: int}>
	 */
	private function ReadMonth(string $file) : array
	{
		if (file_exists($file) == false)
			return [];
		return $this->Decode((string)file_get_contents($file), $file);
	}

	/**
	 * @param string[] $keys
	 */
	private function Add(array $keys, string $field, \DateTimeImmutable $now) : void
	{
		$file = $this->MonthFile($now, 0);
		IO::EnsureExists(dirname($file));
		$handle = fopen($file, 'c+');
		if ($handle === false)
			throw new \RuntimeException('No se pudo abrir el registro de las fichas de la ayuda: ' . $file);
		try
		{
			flock($handle, LOCK_EX);
			$stats = $this->Decode((string)stream_get_contents($handle), $file);
			foreach ($keys as $key)
			{
				if (isset($stats[$key]) == false)
					$stats[$key] = ['exposures' => 0, 'clicks' => 0];
				$stats[$key][$field]++;
			}
			$this->Overwrite($handle, $stats, $file);
		}
		finally
		{
			flock($handle, LOCK_UN);
			fclose($handle);
		}
	}

	/**
	 * @param resource $handle
	 */
	private function Overwrite($handle, array $stats, string $file) : void
	{
		$json = json_encode($stats, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
		if (ftruncate($handle, 0) == false || rewind($handle) == false || fwrite($handle, $json) === false || fflush($handle) == false)
			throw new \RuntimeException('No se pudo registrar el uso de las fichas de la ayuda: ' . $file);
	}

	/**
	 * @return array<string, array{exposures: int, clicks: int}>
	 */
	private function Decode(string $content, string $file) : array
	{
		if (trim($content) == '')
			return [];
		$stats = json_decode($content, true);
		if (is_array($stats) == false)
			throw new \RuntimeException('El registro de las fichas de la ayuda está dañado: ' . $file);
		$clean = [];
		foreach ($stats as $key => $figures)
		{
			$clean[(string)$key] = ['exposures' => (int)($figures['exposures'] ?? 0), 'clicks' => (int)($figures['clicks'] ?? 0)];
		}
		return $clean;
	}
}
