<?php

namespace helena\classes\help;

/** Un módulo, grupo o artículo del árbol de la ayuda. Inmutable. */
final class HelpNode
{
	public const Module = 'module';
	public const Group = 'group';
	public const Entry = 'entry';

	private string $kind;
	private string $slug;
	private int $order;
	private string $diskName;
	private string $path;
	private string $localPath;
	/** @var HelpNode[] */
	private array $children;

	/** @param string $diskName Con prefijo de orden. @param string $path Ruta pública, sin prefijos.
	 * @param HelpNode[] $children */
	public function __construct(string $kind, string $slug, int $order, string $diskName, string $path, string $localPath, array $children)
	{
		$this->kind = $kind;
		$this->slug = $slug;
		$this->order = $order;
		$this->diskName = $diskName;
		$this->path = $path;
		$this->localPath = $localPath;
		$this->children = $children;
	}

	public function Kind() : string
	{
		return $this->kind;
	}

	public function IsGroup() : bool
	{
		return $this->kind == self::Group;
	}

	public function IsEntry() : bool
	{
		return $this->kind == self::Entry;
	}

	/**
	 * Los módulos y los artículos tienen página propia; un grupo lleva a su primer artículo.
	 */
	public function IsPage() : bool
	{
		return $this->kind != self::Group;
	}

	public function Slug() : string
	{
		return $this->slug;
	}

	public function Order() : int
	{
		return $this->order;
	}

	public function DiskName() : string
	{
		return $this->diskName;
	}

	public function Path() : string
	{
		return $this->path;
	}

	public function ParentPath() : string
	{
		$position = strrpos($this->path, '/');
		if ($position === false)
			return '';
		return substr($this->path, 0, $position);
	}

	public function LocalPath() : string
	{
		return $this->localPath;
	}

	/**
	 * El archivo con el contenido: el propio `.md` de un artículo o el `_index.md` de un módulo o grupo.
	 */
	public function DocumentFile() : string
	{
		if ($this->kind == self::Entry)
			return $this->localPath;
		return $this->localPath . '/' . HelpLibrary::IndexFile;
	}

	/**
	 * @return HelpNode[]
	 */
	public function Children() : array
	{
		return $this->children;
	}
}
