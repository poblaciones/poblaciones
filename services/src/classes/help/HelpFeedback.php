<?php

namespace helena\classes\help;

use minga\framework\IO;
use minga\framework\PublicException;

/** Valoraciones de los artículos: un archivo JSON por línea por día, con un límite por conexión y hora. */
final class HelpFeedback
{
	public const MaxPerHour = 10;
	public const MaxCommentLength = 2000;

	private string $folder;

	/**
	 * @param string $folder La carpeta de la ayuda en el almacenamiento.
	 */
	public function __construct(string $folder)
	{
		$this->folder = rtrim($folder, '/');
	}

	/**
	 * @param string $visitor Una huella de la conexión (no la dirección IP).
	 */
	public function CanAccept(string $visitor, \DateTimeImmutable $now) : bool
	{
		$since = $now->getTimestamp() - 3600;
		$count = 0;
		foreach ([$now->modify('-1 day'), $now] as $day)
		{
			foreach ($this->Read($day->format('Y-m-d')) as $entry)
			{
				if ($entry['visitor'] == $visitor && $entry['time'] >= $since)
					$count++;
			}
		}
		return $count < self::MaxPerHour;
	}

	public function AddUseful(string $path, string $visitor, string $account, \DateTimeImmutable $now) : void
	{
		$this->Append(['time' => $now->getTimestamp(), 'path' => $path, 'useful' => true, 'comment' => '', 'visitor' => $visitor, 'account' => $account]);
	}

	public function AddNotUseful(string $path, string $comment, string $visitor, string $account, \DateTimeImmutable $now) : void
	{
		if (mb_strlen($comment) > self::MaxCommentLength)
			throw new PublicException('El comentario no puede superar los ' . self::MaxCommentLength . ' caracteres.');
		$this->Append(['time' => $now->getTimestamp(), 'path' => $path, 'useful' => false, 'comment' => trim($comment), 'visitor' => $visitor, 'account' => $account]);
	}

	private function Append(array $entry) : void
	{
		if (HelpUrls::IsValidPath($entry['path']) == false)
			throw new PublicException('El artículo valorado no existe.');
		$line = json_encode($entry, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
		IO::EnsureExists($this->folder);
		if (file_put_contents($this->File(date('Y-m-d', $entry['time'])), $line . "\n", FILE_APPEND | LOCK_EX) === false)
			throw new \RuntimeException('No se pudo registrar la valoración de la ayuda.');
	}

	/**
	 * @return array<string, array{useful: int, notUseful: int}> Por ruta de artículo.
	 */
	public function Totals(\DateTimeImmutable $since) : array
	{
		$totals = [];
		foreach ($this->EntriesSince($since) as $entry)
		{
			if (isset($totals[$entry['path']]) == false)
				$totals[$entry['path']] = ['useful' => 0, 'notUseful' => 0];
			if ($entry['useful'])
				$totals[$entry['path']]['useful']++;
			else
				$totals[$entry['path']]['notUseful']++;
		}
		return $totals;
	}

	/** @return array<int, array{path: string, date: string, comment: string}> De lo más nuevo a lo más antiguo. */
	public function NegativeComments(\DateTimeImmutable $since) : array
	{
		$comments = [];
		foreach ($this->EntriesSince($since) as $entry)
		{
			if ($entry['useful'] == false && $entry['comment'] != '')
				$comments[] = ['path' => $entry['path'], 'date' => date('Y-m-d', $entry['time']), 'comment' => $entry['comment']];
		}
		return array_reverse($comments);
	}

	/**
	 * @return array[]
	 */
	private function EntriesSince(\DateTimeImmutable $since) : array
	{
		$entries = [];
		if (is_dir($this->folder) == false)
			return $entries;
		$first = $since->format('Y-m-d');
		$days = [];
		foreach (scandir($this->folder) as $name)
		{
			if (preg_match('/^(\d{4}-\d{2}-\d{2})\.txt$/', $name, $match) === 1 && $match[1] >= $first)
				$days[] = $match[1];
		}
		sort($days);
		foreach ($days as $day)
			$entries = array_merge($entries, $this->Read($day));
		return $entries;
	}

	/**
	 * @return array[]
	 */
	private function Read(string $day) : array
	{
		$file = $this->File($day);
		$entries = [];
		if (file_exists($file) == false)
			return $entries;
		foreach (file($file, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line)
		{
			$entry = json_decode($line, true);
			if (is_array($entry))
				$entries[] = $entry;
		}
		return $entries;
	}

	private function File(string $day) : string
	{
		return $this->folder . '/' . $day . '.txt';
	}
}
