<?php

namespace helena\classes\help;

use minga\framework\IO;
use minga\framework\PublicException;

/** Los cambios que el editor de la ayuda escribe en el disco: guardar un artículo con sus capturas, crear, mover y eliminar artículos. Después de escribir, el árbol que ya leyó la biblioteca queda desactualizado: quien sigue trabajando abre una biblioteca nueva. */
final class HelpWriter
{
	private const OrderStep = 10;

	private HelpLibrary $library;

	public function __construct(HelpLibrary $library)
	{
		$this->library = $library;
	}

	/** Escribe el artículo, incorpora las imágenes nuevas y elimina las capturas que el artículo dejó de usar. Si la carpeta de imágenes no está en esta copia del sitio, no se borra nada que no esté.
	 * @param array<string, string> $uploads El archivo de cada captura nueva o reemplazada y su ubicación temporal. */
	public function Save(HelpNode $node, HelpDocument $document, array $uploads) : void
	{
		$used = $document->ImageFiles();
		foreach (array_keys($uploads) as $file)
		{
			if (in_array($file, $used) == false)
				throw new PublicException('La imagen «' . $file . '» no corresponde a ninguna captura del artículo.');
		}
		$previous = [];
		if (file_exists($node->DocumentFile()))
			$previous = HelpDocument::Parse(IO::ReadAllText($node->DocumentFile()))->ImageFiles();

		$this->Write($node->DocumentFile(), $document->ToSource());

		$folder = $this->library->ImageFolder($node);
		if (count($uploads) > 0)
			IO::EnsureExists($folder);
		foreach ($uploads as $file => $temporary)
		{
			if (IO::Copy($temporary, $folder . '/' . $file) == false)
				throw new \RuntimeException('No se pudo guardar la imagen ' . $file . '.');
		}
		foreach ($previous as $file)
		{
			if (in_array($file, $used) == false && file_exists($folder . '/' . $file))
				$this->Remove($folder . '/' . $file);
		}
		$this->RemoveIfEmpty($folder);
	}

	/** Crea un artículo en borrador al final de un módulo o de un grupo. Su nombre sale del título y no cambia si después se cambia el título, para no romper los enlaces. */
	public function CreateEntry(HelpNode $parent, string $title, string $today) : string
	{
		if ($parent->IsEntry())
			throw new PublicException('Un artículo solo se crea dentro de un módulo o de un grupo.');
		$base = (new HelpSlug())->FromText($title);
		if ($base == '')
			throw new PublicException('El título debe tener letras o números.');
		$slug = $base;
		$number = 2;
		while ($this->HasChild($parent, $slug))
		{
			$slug = $base . '-' . $number;
			$number++;
		}
		$order = self::OrderStep;
		$children = $parent->Children();
		if (count($children) > 0)
			$order = $children[count($children) - 1]->Order() + self::OrderStep;

		$document = HelpDocument::Create(['title' => $title, 'summary' => '', 'keywords' => '', 'status' => HelpDocument::StatusDraft, 'updated' => $today],
			[HelpBlock::Text("## Primer apartado\n\nTexto del artículo.")]);
		$file = $parent->LocalPath() . '/' . self::Prefix($order) . '-' . $slug . '.md';
		$this->Write($file, $document->ToSource());
		return $parent->Path() . '/' . $slug;
	}

	/** Ubica un artículo o un grupo a continuación de otro de su mismo nivel (o al comienzo, con `$afterSlug` vacío) y renumera los prefijos de todos. Las rutas públicas y las imágenes no cambian. */
	public function Move(HelpNode $node, string $afterSlug) : void
	{
		$parent = $this->library->Parent($node);
		if ($parent === null)
			throw new PublicException('Los módulos se ordenan en el disco, cambiando el prefijo de su carpeta.');
		$siblings = [];
		foreach ($parent->Children() as $child)
		{
			if ($child->Path() != $node->Path())
				$siblings[] = $child;
		}
		$position = 0;
		if ($afterSlug != '')
		{
			$position = -1;
			for ($i = 0; $i < count($siblings); $i++)
			{
				if ($siblings[$i]->Slug() == $afterSlug)
					$position = $i + 1;
			}
			if ($position < 0)
				throw new PublicException('No existe «' . $afterSlug . '» en el mismo nivel.');
		}
		array_splice($siblings, $position, 0, [$node]);
		for ($i = 0; $i < count($siblings); $i++)
			$this->Rename($parent, $siblings[$i], ($i + 1) * self::OrderStep);
	}

	/**
	 * Elimina un artículo y sus capturas. Los módulos y los grupos se eliminan en el disco.
	 */
	public function Delete(HelpNode $node) : void
	{
		if ($node->IsEntry() == false)
			throw new PublicException('Desde el editor solo se eliminan artículos.');
		$this->Remove($node->LocalPath());
		$folder = $this->library->ImageFolder($node);
		if (is_dir($folder))
			IO::RemoveDirectory($folder);
	}

	private function Rename(HelpNode $parent, HelpNode $node, int $order) : void
	{
		$name = self::Prefix($order) . '-' . $node->Slug();
		if ($node->IsEntry())
			$name .= '.md';
		if ($name == $node->DiskName())
			return;
		if (IO::Move($node->LocalPath(), $parent->LocalPath() . '/' . $name) == false)
			throw new \RuntimeException('No se pudo renombrar ' . $this->library->Relative($node->LocalPath()) . ' como ' . $name . '.');
	}

	private function Write(string $file, string $text) : void
	{
		if (IO::WriteAllText($file, $text) == false)
			throw new \RuntimeException('No se pudo escribir ' . $this->library->Relative($file) . '.');
	}

	private function Remove(string $file) : void
	{
		if (IO::Delete($file) == false)
			throw new \RuntimeException('No se pudo eliminar ' . $this->library->Relative($file) . '.');
	}

	private function HasChild(HelpNode $parent, string $slug) : bool
	{
		foreach ($parent->Children() as $child)
		{
			if ($child->Slug() == $slug)
				return true;
		}
		return false;
	}

	private function RemoveIfEmpty(string $folder) : void
	{
		if (is_dir($folder) && count(scandir($folder)) == 2)
			rmdir($folder);
	}

	private static function Prefix(int $order) : string
	{
		return str_pad((string)$order, 2, '0', STR_PAD_LEFT);
	}
}
