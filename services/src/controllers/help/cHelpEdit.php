<?php

namespace helena\controllers\help;

use helena\classes\App;
use helena\classes\help\HelpAccess;
use helena\classes\help\HelpAudience;
use helena\classes\help\HelpBlock;
use helena\classes\help\HelpDate;
use helena\classes\help\HelpDestinations;
use helena\classes\help\HelpDocument;
use helena\classes\help\HelpNode;
use helena\classes\help\HelpSite;
use helena\classes\help\HelpWriter;
use minga\framework\Params;
use minga\framework\PublicException;

/** La edición de la ayuda: vista previa de los bloques, guardado de un artículo con sus capturas, alta, cambio de ubicación y baja de artículos. */
class cHelpEdit
{
	public const MaxImageSizeMb = 3;

	private HelpSite $site;

	public function __construct(HelpSite $site)
	{
		$this->site = $site;
	}

	public function Post()
	{
		HelpAccess::CheckWrite((string)Params::SafeServer('HTTP_X_HELP_CSRF'));
		if (isset($_GET['preview']))
			return App::Json($this->Preview());
		if (isset($_GET['save']))
			return App::Json($this->Save());
		if (isset($_GET['create']))
			return App::Json($this->Create());
		if (isset($_GET['move']))
			return App::Json($this->Move());
		if (isset($_GET['delete']))
			return App::Json($this->Delete());
		throw new PublicException('La acción de la ayuda no existe.');
	}

	private function Preview() : array
	{
		$node = $this->Node((string)Params::SafePost('path'));
		$document = $this->PostedDocument();
		$pending = json_decode((string)Params::SafePost('pending'), true);
		if (is_array($pending) == false)
			$pending = [];
		$page = $this->site->Page(HelpAudience::Administration(), new \DateTimeImmutable());
		$rendered = App::Render('helpBlocks.html.twig', ['blocks' => $page->Blocks($node, $document, $pending)]);
		return ['html' => $rendered->getContent(), 'source' => $document->ToSource()];
	}

	private function Save() : array
	{
		$node = $this->Node((string)Params::SafePost('path'));
		$document = $this->PostedDocument()->WithUpdated(HelpDate::Today(new \DateTimeImmutable()));
		$this->CheckComplete($document);
		$writer = new HelpWriter($this->site->Library());
		$writer->Save($node, $document, $this->Uploads($document));
		return ['url' => $this->site->Urls()->Page($node->Path())];
	}

	private function Create() : array
	{
		$parent = $this->Node((string)Params::SafePost('parent'));
		$title = trim((string)Params::SafePost('title'));
		if ($title == '')
			throw new PublicException('Indique el título del artículo.');
		$writer = new HelpWriter($this->site->Library());
		$path = $writer->CreateEntry($parent, $title, HelpDate::Today(new \DateTimeImmutable()));
		return ['url' => $this->site->Urls()->Page($path)];
	}

	private function Move() : array
	{
		$node = $this->Node((string)Params::SafePost('path'));
		$writer = new HelpWriter($this->site->Library());
		$writer->Move($node, (string)Params::SafePost('after'));
		return ['url' => $this->site->Urls()->Page($node->Path())];
	}

	private function Delete() : array
	{
		$node = $this->Node((string)Params::SafePost('path'));
		$module = $this->site->Library()->Module($node);
		$writer = new HelpWriter($this->site->Library());
		$writer->Delete($node);
		return ['url' => $this->site->Urls()->Page($module->Path())];
	}

	private function Node(string $path) : HelpNode
	{
		$node = $this->site->Library()->Find($path);
		if ($node === null)
			throw new PublicException('El artículo «' . $path . '» no existe.');
		return $node;
	}

	/**
	 * El artículo que envía el editor: `document` es un JSON con `meta` y `blocks` (los de `HelpBlock::ToArray`).
	 */
	private function PostedDocument() : HelpDocument
	{
		$posted = json_decode((string)Params::SafePost('document'), true);
		if (is_array($posted) == false || isset($posted['meta']) == false || isset($posted['blocks']) == false)
			throw new PublicException('El artículo enviado está incompleto.');
		$blocks = [];
		foreach ($posted['blocks'] as $values)
		{
			$blocks[] = HelpBlock::FromArray((array)$values);
		}
		return HelpDocument::Create((array)$posted['meta'], $blocks);
	}

	private function CheckComplete(HelpDocument $document) : void
	{
		$destinations = new HelpDestinations();
		if ($document->GotoKey() != '' && $destinations->Has($document->GotoKey()) == false)
			throw new PublicException('El destino «' . $document->GotoKey() . '» no existe.');
		foreach ($document->Blocks() as $block)
		{
			if ($block->IsImage() && $block->Summary() == '')
				throw new PublicException('La captura ' . $block->File() . ' no tiene resumen.');
		}
		$files = $document->ImageFiles();
		if (count($files) != count(array_unique($files)))
			throw new PublicException('Dos capturas usan el mismo archivo.');
	}

	/** Las imágenes elegidas en el editor (`images[<archivo>]`), verificadas.
	 * @return array<string, string> El archivo de la captura y su ubicación temporal. */
	private function Uploads(HelpDocument $document) : array
	{
		$uploads = [];
		if (isset($_FILES['images']) == false)
			return $uploads;
		foreach ($_FILES['images']['tmp_name'] as $file => $temporary)
		{
			$this->CheckUpload($document, $file, $temporary);
			$uploads[$file] = $temporary;
		}
		return $uploads;
	}

	private function CheckUpload(HelpDocument $document, string $file, string $temporary) : void
	{
		if ($_FILES['images']['error'][$file] != UPLOAD_ERR_OK || is_uploaded_file($temporary) == false)
			throw new PublicException('No se recibió la imagen ' . $file . '.');
		if ($_FILES['images']['size'][$file] > self::MaxImageSizeMb * 1024 * 1024)
			throw new PublicException('La imagen ' . $file . ' supera los ' . self::MaxImageSizeMb . ' MB.');
		if (getimagesize($temporary) === false)
			throw new PublicException('El archivo elegido para ' . $file . ' no es una imagen.');
		if (in_array($file, $document->ImageFiles()) == false)
			throw new PublicException('La imagen ' . $file . ' no corresponde a ninguna captura del artículo.');
	}
}
