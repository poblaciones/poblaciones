<?php

namespace helena\classes\help;

use minga\framework\IO;

/**
 * Lo que se publicó por última vez: un archivo con una línea `ruta<TAB>hash` por cada artículo y captura.
 * Comparado con lo que hay en el disco, da lo editado desde el sitio.
 */
final class HelpPublication
{
	private const Folders = ['entries', 'images'];

	private string $contentFolder;
	private string $manifestFile;

	public function __construct(string $contentFolder, string $manifestFile)
	{
		$this->contentFolder = rtrim($contentFolder, '/');
		$this->manifestFile = $manifestFile;
	}

	public function ContentFolder() : string
	{
		return $this->contentFolder;
	}

	public function Record() : void
	{
		$lines = '';
		foreach ($this->CurrentHashes() as $path => $hash)
		{
			$lines .= $path . "\t" . $hash . "\n";
		}
		IO::EnsureExists(dirname($this->manifestFile));
		if (file_put_contents($this->manifestFile, $lines, LOCK_EX) === false)
			throw new \RuntimeException('No se pudo registrar la publicación de la ayuda.');
	}

	/**
	 * Los archivos nuevos o modificados. Sin una publicación registrada, son todos.
	 *
	 * @return array<string, string> El hash actual de cada ruta relativa a `help/`.
	 */
	public function Changed() : array
	{
		$published = $this->PublishedHashes();
		$changed = [];
		foreach ($this->CurrentHashes() as $path => $hash)
		{
			if (isset($published[$path]) == false || $published[$path] != $hash)
				$changed[$path] = $hash;
		}
		return $changed;
	}

	/**
	 * @return string[] Las rutas publicadas que ya no existen.
	 */
	public function Removed() : array
	{
		return array_keys(array_diff_key($this->PublishedHashes(), $this->CurrentHashes()));
	}

	/**
	 * En los artículos no cuenta el fin de línea: git en Windows puede cambiarlo sin que cambie el contenido.
	 */
	public static function Hash(string $file) : string
	{
		$content = file_get_contents($file);
		if ($content === false)
			throw new \RuntimeException('No se pudo leer ' . $file . '.');
		if (pathinfo($file, PATHINFO_EXTENSION) == 'md')
			$content = str_replace("\r\n", "\n", $content);
		return hash('sha256', $content);
	}

	private function CurrentHashes() : array
	{
		$hashes = [];
		foreach (self::Folders as $folder)
		{
			$root = $this->contentFolder . '/' . $folder;
			if (is_dir($root))
			{
				$iterator = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($root, \FilesystemIterator::SKIP_DOTS));
				foreach ($iterator as $file)
				{
					if ($file->isFile())
					{
						$path = str_replace('\\', '/', substr($file->getPathname(), strlen($this->contentFolder) + 1));
						$hashes[$path] = self::Hash($file->getPathname());
					}
				}
			}
		}
		ksort($hashes);
		return $hashes;
	}

	private function PublishedHashes() : array
	{
		if (file_exists($this->manifestFile) == false)
			return [];
		$hashes = [];
		foreach (file($this->manifestFile, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line)
		{
			[$path, $hash] = explode("\t", $line);
			$hashes[$path] = $hash;
		}
		return $hashes;
	}
}
