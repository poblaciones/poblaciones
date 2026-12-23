<?php

namespace helena\classes\help;

use minga\framework\IO;
use minga\framework\PublicException;
use minga\framework\Str;

/** La ayuda en disco. El árbol de carpetas es el índice: el prefijo numérico fija el orden y la ruta pública, sin prefijos, es también la carpeta de las imágenes del artículo. */
final class HelpLibrary
{
	public const IndexFile = '_index.md';
	private const NamePattern = '/^(\d+)-([a-z0-9]+(?:-[a-z0-9]+)*)$/';

	private string $root;
	/** @var HelpNode[]|null */
	private ?array $modules = null;
	/** @var array<string, HelpNode> */
	private array $byPath = [];
	/** @var array<string, HelpDocument> */
	private array $documents = [];
	/** @var string[] */
	private array $ignored = [];

	/**
	 * @param string $root La carpeta `help` del sitio.
	 */
	public function __construct(string $root)
	{
		$this->root = rtrim($root, '/');
	}

	public function EntriesPath() : string
	{
		return $this->root . '/entries';
	}

	public function ImagesPath() : string
	{
		return $this->root . '/images';
	}

	/**
	 * @return HelpNode[]
	 */
	public function Modules() : array
	{
		if ($this->modules === null)
			$this->modules = $this->ReadFolder($this->EntriesPath(), '', 0);
		return $this->modules;
	}

	public function Find(string $path) : ?HelpNode
	{
		$this->Modules();
		if (isset($this->byPath[$path]) == false)
			return null;
		return $this->byPath[$path];
	}

	public function Document(HelpNode $node) : HelpDocument
	{
		$file = $node->DocumentFile();
		if (isset($this->documents[$file]) == false)
		{
			if (file_exists($file) == false)
				throw new PublicException('Falta el archivo ' . $this->Relative($file) . '.');
			$this->documents[$file] = HelpDocument::Parse(IO::ReadAllText($file));
		}
		return $this->documents[$file];
	}

	/** @return HelpNode[] Módulos y artículos, en el orden del índice. */
	public function Pages() : array
	{
		$pages = [];
		foreach ($this->Modules() as $module)
			$pages = array_merge($pages, $this->ModulePages($module));
		return $pages;
	}

	/** @return HelpNode[] El módulo y sus artículos, en el orden del índice. */
	public function ModulePages(HelpNode $module) : array
	{
		$pages = [$module];
		foreach ($this->Descendants($module) as $node)
		{
			if ($node->IsEntry())
				$pages[] = $node;
		}
		return $pages;
	}

	/**
	 * @return HelpNode[]
	 */
	public function Descendants(HelpNode $node) : array
	{
		$nodes = [];
		foreach ($node->Children() as $child)
		{
			$nodes[] = $child;
			$nodes = array_merge($nodes, $this->Descendants($child));
		}
		return $nodes;
	}

	/** @return HelpNode[] Del módulo al padre inmediato. */
	public function Ancestors(HelpNode $node) : array
	{
		$ancestors = [];
		$path = $node->ParentPath();
		while ($path != '')
		{
			$ancestor = $this->Find($path);
			array_unshift($ancestors, $ancestor);
			$path = $ancestor->ParentPath();
		}
		return $ancestors;
	}

	public function Parent(HelpNode $node) : ?HelpNode
	{
		if ($node->ParentPath() == '')
			return null;
		return $this->Find($node->ParentPath());
	}

	public function Module(HelpNode $node) : HelpNode
	{
		$ancestors = $this->Ancestors($node);
		if (count($ancestors) == 0)
			return $node;
		return $ancestors[0];
	}

	/**
	 * Un borrador oculta también lo que contiene: un artículo de un módulo en borrador no se publica.
	 */
	public function IsVisible(HelpNode $node, HelpAudience $audience) : bool
	{
		if ($audience->SeesDrafts())
			return true;
		if ($this->Document($node)->IsDraft())
			return false;
		foreach ($this->Ancestors($node) as $ancestor)
		{
			if ($this->Document($ancestor)->IsDraft())
				return false;
		}
		return true;
	}

	public function ImageFolder(HelpNode $node) : string
	{
		return $this->ImagesPath() . '/' . $node->Path();
	}

	public function ImageFile(HelpNode $node, string $file) : string
	{
		return $this->ImageFolder($node) . '/' . $file;
	}

	/**
	 * La fecha de modificación más reciente de los textos: cambia cuando se edita, agrega, mueve o quita un artículo.
	 */
	public function Version() : int
	{
		$version = 0;
		foreach ($this->Pages() as $node)
			$version = max($version, (int)filemtime($node->DocumentFile()));
		foreach ($this->byPath as $node)
		{
			if ($node->IsEntry() == false)
				$version = max($version, (int)filemtime($node->LocalPath()));
		}
		return $version;
	}

	/** @return string[] Nombres de `entries/` sin la forma `NN-nombre`, que no forman parte de la ayuda. */
	public function IgnoredNames() : array
	{
		$this->Modules();
		return $this->ignored;
	}

	/**
	 * La ruta relativa a la carpeta de la ayuda (`entries/10-perfiles/40-preferencias.md`), para los mensajes.
	 */
	public function Relative(string $file) : string
	{
		if (Str::StartsWith($file, $this->root . '/'))
			return 'help/' . substr($file, strlen($this->root) + 1);
		return $file;
	}

	/**
	 * @return HelpNode[]
	 */
	private function ReadFolder(string $folder, string $parentPath, int $depth) : array
	{
		$items = [];
		if (is_dir($folder) == false)
			return $items;
		foreach (scandir($folder) as $name)
		{
			$item = $this->ReadItem($folder, $name, $parentPath, $depth);
			if ($item !== null)
				$items[] = $item;
		}
		usort($items, function(HelpNode $a, HelpNode $b) : int {
			if ($a->Order() == $b->Order())
				return strcmp($a->Slug(), $b->Slug());
			return $a->Order() - $b->Order();
		});
		return $items;
	}

	private function ReadItem(string $folder, string $name, string $parentPath, int $depth) : ?HelpNode
	{
		if ($name == '.' || $name == '..' || $name == self::IndexFile)
			return null;
		$fullPath = $folder . '/' . $name;
		$isFolder = is_dir($fullPath);
		$base = $name;
		if ($isFolder == false)
		{
			if (Str::EndsWith($name, '.md') == false || $depth == 0)
				return $this->Ignore($fullPath);
			$base = substr($name, 0, -3);
		}
		if (preg_match(self::NamePattern, $base, $match) !== 1)
			return $this->Ignore($fullPath);

		$slug = $match[2];
		$path = $slug;
		if ($parentPath != '')
			$path = $parentPath . '/' . $slug;
		if (isset($this->byPath[$path]))
			throw new PublicException('Dos elementos de la ayuda usan la ruta «' . $path . '»: ' . $this->Relative($fullPath) . ' y ' . $this->Relative($this->byPath[$path]->LocalPath()) . '.');

		$kind = HelpNode::Entry;
		$children = [];
		if ($isFolder)
		{
			$kind = HelpNode::Group;
			if ($depth == 0)
				$kind = HelpNode::Module;
			$children = $this->ReadFolder($fullPath, $path, $depth + 1);
		}
		$node = new HelpNode($kind, $slug, (int)$match[1], $name, $path, $fullPath, $children);
		$this->byPath[$path] = $node;
		return $node;
	}

	private function Ignore(string $fullPath) : null
	{
		$this->ignored[] = $this->Relative($fullPath);
		return null;
	}
}
