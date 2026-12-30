<?php

namespace helena\services\content\videographies;

use helena\db\content\VideographyScriptModel;
use helena\services\content\MediaStorage;
use minga\framework\PublicException;

/** Las piezas de voz se graban fuera del sitio: acá se arma el catálogo pendiente y se reciben. */
class VoiceLibrary
{
	public const FOLDER = 'voice';
	public const INDEX = 'indice.json';
	private const CATALOG = 'catalogo.json';
	private const BATCH = 500;
	private const PIECE_NAME = '/^[A-Za-z0-9_-]+\.mp3$/D';

	private MediaStorage $storage;
	private VideographyScriptModel $model;

	public function __construct(?MediaStorage $storage = null)
	{
		if ($storage === null)
			$storage = MediaStorage::FromProjectStorage();
		$this->storage = $storage;
		$this->model = new VideographyScriptModel();
	}

	/** Piezas necesarias, de la más usada a la menos usada. La clave indica si la pieza cierra la oración. */
	public function Catalog() : array
	{
		$pieces = [];
		$afterId = 0;
		do
		{
			$rows = $this->model->Stored($afterId, self::BATCH);
			foreach ($rows as $row)
			{
				$script = VideographyStore::Decode($row['vsc_script'], $row['vsc_hash']);
				foreach ($script['lineas'] as $line)
					self::AddLine($pieces, $line, $row['vto_key']);
				$afterId = intval($row['vsc_id']);
			}
		}
		while (count($rows) === self::BATCH);

		foreach ($pieces as $key => $piece)
		{
			$pieces[$key]['temas'] = array_keys($piece['temas']);
			arsort($piece['signos']);
			$pieces[$key]['signo'] = (string) array_key_first($piece['signos']);
			unset($pieces[$key]['signos']);
		}
		uasort($pieces, fn($one, $other) => $other['usos'] <=> $one['usos']);
		return ['piezas' => $pieces, 'presentes' => $this->StoredPieces()];
	}

	private function StoredPieces() : array
	{
		$folder = dirname($this->storage->FullPath(self::FOLDER . '/' . self::INDEX));
		if (!is_dir($folder))
			return [];
		return array_map('basename', glob($folder . '/*.mp3'));
	}

	private static function AddLine(array &$pieces, array $line, string $topic) : void
	{
		$position = 0;
		$last = count($line['tramos']) - 1;
		foreach ($line['tramos'] as $index => $segment)
		{
			$position = mb_strpos(mb_strtolower($line['texto']), mb_strtolower($segment), $position) + mb_strlen($segment);
			$closes = $index === $last;
			$key = self::Key($segment, $closes);
			$sign = '';
			if (!$closes)
				$sign = trim(mb_substr($line['texto'], $position, 1));
			if (!isset($pieces[$key]))
				$pieces[$key] = ['texto' => $segment, 'cierra' => $closes, 'entera' => $last === 0, 'usos' => 0, 'temas' => [], 'signos' => []];
			if (!isset($pieces[$key]['signos'][$sign]))
				$pieces[$key]['signos'][$sign] = 0;
			$pieces[$key]['usos']++;
			$pieces[$key]['signos'][$sign]++;
			$pieces[$key]['temas'][$topic] = true;
		}
	}

	/** La misma clave que arma el reproductor: el texto en minúsculas y si cierra la oración. */
	private static function Key(string $segment, bool $closes) : string
	{
		return mb_strtolower($segment) . '|' . intval($closes);
	}

	/** Cada oración del guion con lo que hay grabado de sus tramos, en el índice y en disco. */
	public function Diagnose(array $script) : array
	{
		$index = $this->ReadIndex();
		$lines = [];
		foreach ($script['lineas'] as $line)
		{
			$pieces = [];
			$last = count($line['tramos']) - 1;
			foreach ($line['tramos'] as $position => $segment)
				$pieces[] = $this->DiagnosePiece($index, self::Key($segment, $position === $last), $segment);
			$lines[] = ['Scene' => $line['escena'], 'Text' => $line['texto'], 'Pieces' => $pieces];
		}
		return $lines;
	}

	private function ReadIndex() : array
	{
		$path = $this->storage->FullPath(self::FOLDER . '/' . self::INDEX);
		if (!is_file($path))
			return [];
		return json_decode(file_get_contents($path), true, 512, JSON_THROW_ON_ERROR);
	}

	private function DiagnosePiece(array $index, string $key, string $segment) : array
	{
		$piece = ['Key' => $key, 'Text' => $segment, 'Entry' => null, 'Bytes' => null, 'Modified' => null];
		if (isset($index[$key]))
		{
			$piece['Entry'] = $index[$key];
			$file = $this->storage->FullPath(self::FOLDER . '/' . $index[$key]['archivo']);
			if (is_file($file))
			{
				$piece['Bytes'] = filesize($file);
				$piece['Modified'] = date('Y-m-d H:i', filemtime($file));
			}
		}
		return $piece;
	}

	/** Recibe un mp3 o el índice. El índice se sube al final, y solo puede nombrar piezas presentes. */
	public function Store(string $sourceFile, string $name) : void
	{
		if ($name === self::INDEX)
		{
			json_decode(file_get_contents($sourceFile), true, 512, JSON_THROW_ON_ERROR);
		}
		elseif (preg_match(self::PIECE_NAME, $name) !== 1)
			throw new PublicException('El nombre del archivo de voz no es válido.');
		$this->storage->Place($sourceFile, self::FOLDER . '/' . $name);
	}

	/** Cantidad de piezas presentes y fecha de la última sincronización. */
	public function Status() : array
	{
		$folder = dirname($this->storage->FullPath(self::FOLDER . '/' . self::INDEX));
		$pieces = count($this->StoredPieces());
		$lastSync = null;
		$index = $folder . '/' . self::INDEX;
		if (is_file($index))
			$lastSync = date('Y-m-d H:i', filemtime($index));
		return ['Pieces' => $pieces, 'LastSync' => $lastSync, 'IndexVersion' => $this->IndexVersion()];
	}

	public function IndexVersion() : ?string
	{
		$index = $this->storage->FullPath(self::FOLDER . '/' . self::INDEX);
		if (!is_file($index))
			return null;
		return MediaStorage::Version($index);
	}
}
