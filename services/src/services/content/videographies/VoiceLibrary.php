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
			$key = mb_strtolower($segment) . '|' . intval($closes);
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
