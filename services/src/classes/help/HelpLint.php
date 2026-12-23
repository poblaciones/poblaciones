<?php

namespace helena\classes\help;

use minga\framework\PublicException;
use minga\framework\Str;

/** Revisión de la ayuda en disco (`help/revisar.php`). */
final class HelpLint
{
	private HelpLibrary $library;
	private HelpDestinations $destinations;
	private string $sourceRoot;

	/**
	 * @param string $sourceRoot La carpeta `src/`, para comprobar las rutas del dato `code`.
	 */
	public function __construct(HelpLibrary $library, HelpDestinations $destinations, string $sourceRoot)
	{
		$this->library = $library;
		$this->destinations = $destinations;
		$this->sourceRoot = rtrim($sourceRoot, '/');
	}

	/** @return string[] Problemas de formato y enlaces; las imágenes, solo si está `help/images`. */
	public function Problems() : array
	{
		$problems = [];
		try
		{
			$pages = $this->library->Pages();
		}
		catch (PublicException $exception)
		{
			return [$exception->getMessage()];
		}
		foreach ($this->library->IgnoredNames() as $name)
			$problems[] = $name . ': no sigue la forma NN-nombre y queda fuera de la ayuda.';
		$valid = [];
		foreach ($pages as $node)
		{
			try
			{
				$document = $this->library->Document($node);
			}
			catch (PublicException $exception)
			{
				$problems[] = $this->library->Relative($node->DocumentFile()) . ': ' . $exception->getMessage();
				$document = null;
			}
			if ($document !== null)
			{
				$valid[] = $node;
				$problems = array_merge($problems, $this->PageProblems($node, $document));
			}
		}
		foreach ($this->library->Descendants($this->RootGroups()) as $node)
		{
			if ($node->IsGroup() && file_exists($node->DocumentFile()) == false)
				$problems[] = $this->library->Relative($node->LocalPath()) . ': el grupo no tiene _index.md con su título.';
		}
		return array_merge($problems, $this->OrphanImages($valid));
	}

	/** @param string[] $changedFiles Rutas relativas a `src/`.
	 * @return array<int, array{path: string, title: string, file: string, matches: string[]}> */
	public function Affected(array $changedFiles) : array
	{
		$affected = [];
		foreach ($this->library->Pages() as $node)
		{
			$document = $this->library->Document($node);
			$matches = [];
			foreach ($changedFiles as $changed)
			{
				$changed = ltrim(trim($changed), './');
				foreach ($document->CodePaths() as $code)
				{
					if ($changed != '' && ($changed == $code || (Str::EndsWith($code, '/') && Str::StartsWith($changed, $code))))
						$matches[] = $changed;
				}
			}
			if (count($matches) > 0)
			{
				$affected[] = ['path' => $node->Path(), 'title' => $document->Title(),
					'file' => $this->library->Relative($node->DocumentFile()), 'matches' => array_values(array_unique($matches))];
			}
		}
		return $affected;
	}

	/**
	 * @return string[]
	 */
	private function PageProblems(HelpNode $node, HelpDocument $document) : array
	{
		$file = $this->library->Relative($node->DocumentFile());
		$problems = [];
		if ($document->Summary() == '')
			$problems[] = $file . ': falta el resumen (summary).';
		if ($document->Keywords() == '' && $document->IsDraft() == false)
			$problems[] = $file . ': faltan las palabras clave (keywords).';
		if ($document->Updated() == '')
			$problems[] = $file . ': falta la fecha de actualización (updated).';
		if ($document->GotoKey() != '' && $this->destinations->Has($document->GotoKey()) == false)
			$problems[] = $file . ': el destino «' . $document->GotoKey() . '» no existe.';
		$problems = array_merge($problems, $this->HomeProblems($node, $document, $file));
		foreach ($document->CodePaths() as $code)
		{
			if (file_exists($this->sourceRoot . '/' . $code) == false)
				$problems[] = $file . ': el código relacionado ' . $code . ' no existe.';
		}
		$problems = array_merge($problems, $this->ConsecutiveImageProblems($document, $file));
		$checkImages = is_dir($this->library->ImagesPath());
		if ($checkImages && $document->Cover() != '' && file_exists($this->library->ImageFile($node, $document->Cover())) == false)
			$problems[] = $file . ': falta la portada ' . $this->library->Relative($this->library->ImageFile($node, $document->Cover())) . '.';
		foreach ($document->Blocks() as $block)
		{
			if ($block->IsImage())
			{
				if ($block->Summary() == '')
					$problems[] = $file . ': la captura ' . $block->File() . ' no tiene resumen.';
				if ($block->Captured() == '')
					$problems[] = $file . ': la captura ' . $block->File() . ' no tiene fecha (captured).';
				if ($checkImages && file_exists($this->library->ImageFile($node, $block->File())) == false)
					$problems[] = $file . ': falta la imagen ' . $this->library->Relative($this->library->ImageFile($node, $block->File())) . '.';
			}
			else
				$problems = array_merge($problems, $this->LinkProblems($file, $block->Markdown()));
		}
		return $problems;
	}

	/**
	 * Dos capturas seguidas no dejan saber para qué está la segunda. La excepción es la comparación: lado a lado
	 * (hasta medio ancho) y cada una con su pie.
	 *
	 * @return string[]
	 */
	private function ConsecutiveImageProblems(HelpDocument $document, string $file) : array
	{
		$problems = [];
		$previous = null;
		foreach ($document->Blocks() as $block)
		{
			if ($previous !== null && $previous->IsImage() && $block->IsImage())
			{
				if ($this->IsComparison($previous) == false || $this->IsComparison($block) == false)
					$problems[] = $file . ': entre ' . $previous->File() . ' y ' . $block->File() . ' falta un párrafo que presente la segunda.';
			}
			$previous = $block;
		}
		return $problems;
	}

	private function IsComparison(HelpBlock $block) : bool
	{
		return $block->Width() <= 50 && $block->Caption() != '';
	}

	/** @return string[] Solo un artículo pide ficha de portada, y su sección debe existir. */
	private function HomeProblems(HelpNode $node, HelpDocument $document, string $file) : array
	{
		$problems = [];
		if ($document->HomePosition() !== null && $node->IsEntry() == false)
			$problems[] = $file . ': el dato home con un número es solo para artículos; los módulos ocupan su lugar por el prefijo del nombre.';
		if ($document->IsHiddenFromHome() && $node->IsEntry())
			$problems[] = $file . ': el dato home: no es solo para módulos; un artículo sin ficha simplemente no declara home.';
		if ($document->HomeSection() != '')
		{
			$ids = array_column((new HelpMarkup(new HelpUrls()))->Sections($document), 'id');
			if (in_array($document->HomeSection(), $ids) == false)
				$problems[] = $file . ': la sección «' . $document->HomeSection() . '» (dato homeSection) no existe en el artículo.';
		}
		return $problems;
	}

	/**
	 * @return string[]
	 */
	private function LinkProblems(string $file, string $markdown) : array
	{
		$problems = [];
		preg_match_all('/\]\((help|goto):([^)#\s]*)/', $markdown, $links, PREG_SET_ORDER);
		foreach ($links as $link)
		{
			if ($link[1] == 'help' && $this->library->Find($link[2]) === null)
				$problems[] = $file . ': el enlace help:' . $link[2] . ' no lleva a ningún artículo.';
			if ($link[1] == 'goto' && $this->destinations->Has($link[2]) == false)
				$problems[] = $file . ': el destino goto:' . $link[2] . ' no existe.';
		}
		return $problems;
	}

	/** @param HelpNode[] $pages
	 * @return string[] Las imágenes que ningún artículo usa. */
	private function OrphanImages(array $pages) : array
	{
		$problems = [];
		$used = [];
		foreach ($pages as $node)
		{
			foreach ($this->library->Document($node)->ImageFiles() as $file)
				$used[] = $this->WithForwardSlashes($this->library->ImageFile($node, $file));
		}
		$root = $this->library->ImagesPath();
		if (is_dir($root) == false)
			return $problems;
		$files = new \RecursiveIteratorIterator(new \RecursiveDirectoryIterator($root, \FilesystemIterator::SKIP_DOTS));
		foreach ($files as $file)
		{
			if (in_array($this->WithForwardSlashes($file->getPathname()), $used) == false)
				$problems[] = $this->WithForwardSlashes($this->library->Relative($file->getPathname())) . ': ningún artículo usa esta imagen.';
		}
		sort($problems);
		return $problems;
	}

	// En Windows el recorrido de carpetas separa con `\`, y las rutas armadas desde los artículos, con `/`.
	private function WithForwardSlashes(string $path) : string
	{
		return str_replace('\\', '/', $path);
	}

	/**
	 * Un nodo sin contenido propio cuyos hijos son los módulos, para recorrer todos los grupos.
	 */
	private function RootGroups() : HelpNode
	{
		return new HelpNode(HelpNode::Group, '', 0, '', '', $this->library->EntriesPath(), $this->library->Modules());
	}
}
