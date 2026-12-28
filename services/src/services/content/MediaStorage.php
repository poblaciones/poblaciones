<?php

namespace helena\services\content;

use helena\classes\Paths;
use minga\framework\IO;
use minga\framework\PublicException;

/** Carpeta de medios. Las rutas relativas («reels/archivo.mp4») son las que se guardan en la base. */
class MediaStorage
{
	public const REELS = 'reels';
	public const TUTORIALS = 'tutorials';
	public const VIDEOGRAPHS = 'videographs';
	public const PAGES = 'pages';
	public const WORKS = 'works';
	public const LOGOS = 'logos';
	public const VOICE = 'voice';

	private const RELATIVE_PATTERN = '#^(reels|tutorials|videographs|pages|works|logos|voice)/[A-Za-z0-9_-]+\.[a-z0-9]+$#D';

	private string $root;

	public function __construct(string $root)
	{
		$this->root = rtrim($root, '/\\');
	}

	public static function FromProjectStorage() : MediaStorage
	{
		return new MediaStorage(Paths::GetContentFolder());
	}

	public static function IsValidPath(string $relativePath) : bool
	{
		return preg_match(self::RELATIVE_PATTERN, $relativePath) === 1;
	}

	public function FullPath(string $relativePath) : string
	{
		if (!self::IsValidPath($relativePath))
			throw new PublicException('La ruta del archivo no es válida.');
		return $this->root . '/' . $relativePath;
	}

	/** Mueve el archivo a la carpeta, con una huella de su contenido en el nombre. Devuelve la ruta relativa. */
	public function Store(string $sourceFile, string $folder, string $name, string $extension) : string
	{
		$fingerprint = self::Version($sourceFile);
		$relativePath = $folder . '/' . $name . '_' . $fingerprint . '.' . strtolower($extension);
		$target = $this->FullPath($relativePath);
		IO::EnsureExists(dirname($target));
		if (!rename($sourceFile, $target))
			throw new PublicException('No se pudo guardar el archivo en la carpeta de medios.');
		return $relativePath;
	}

	/** Guarda el archivo con el nombre dado, reemplazando al que hubiera. */
	public function Place(string $sourceFile, string $relativePath) : void
	{
		$target = $this->FullPath($relativePath);
		IO::EnsureExists(dirname($target));
		if (!rename($sourceFile, $target))
			throw new PublicException('No se pudo guardar el archivo en la carpeta de medios.');
	}

	public function Move(string $fromRelativePath, string $toRelativePath) : void
	{
		if ($fromRelativePath === $toRelativePath)
			return;
		$source = $this->FullPath($fromRelativePath);
		if (!is_file($source))
			throw new PublicException('Falta el archivo «' . $fromRelativePath . '» en la carpeta de medios.');
		if (is_file($this->FullPath($toRelativePath)))
			throw new PublicException('Ya hay un archivo llamado «' . $toRelativePath . '».');
		$this->Place($source, $toRelativePath);
	}

	public static function Version(string $file) : string
	{
		return substr(hash_file('sha256', $file), 0, 8);
	}

	public function Delete(?string $relativePath) : void
	{
		if ($relativePath !== null && $relativePath !== '' && is_file($this->FullPath($relativePath)))
			unlink($this->FullPath($relativePath));
	}

	public function UsedBytes() : int
	{
		if (!is_dir($this->root))
			return 0;
		$total = 0;
		$files = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($this->root, \FilesystemIterator::SKIP_DOTS));
		foreach ($files as $file)
			$total += $file->getSize();
		return $total;
	}
}
