<?php

namespace helena\classes\help;

/** Datos de las pantallas de la ayuda para las plantillas y el editor. */
final class HelpPage
{
	public const OldCaptureDays = 365;

	private HelpLibrary $library;
	private HelpMarkup $markup;
	private HelpUrls $urls;
	private HelpAudience $audience;
	private \DateTimeImmutable $now;

	public function __construct(HelpLibrary $library, HelpMarkup $markup, HelpUrls $urls, HelpAudience $audience, \DateTimeImmutable $now)
	{
		$this->library = $library;
		$this->markup = $markup;
		$this->urls = $urls;
		$this->audience = $audience;
		$this->now = $now;
	}

	/** @return array<int, array{key: string, title: string, summary: string, icon: string, url: string, draft: bool}> */
	public function Home() : array
	{
		$positioned = [];
		foreach ($this->library->Modules() as $module)
		{
			if ($this->library->IsVisible($module, $this->audience))
			{
				$document = $this->library->Document($module);
				if ($document->IsHiddenFromHome() == false)
				{
					$positioned[] = ['position' => $module->Order(), 'card' => [
						'key' => $module->Path(), 'title' => $document->Title(), 'summary' => $document->Summary(), 'icon' => $this->Icon($document),
						'url' => $this->urls->Page($module->Path()), 'draft' => $document->IsDraft(),
					]];
				}
				foreach ($this->HomeShortcuts($module) as $shortcut)
					$positioned[] = $shortcut;
			}
		}
		usort($positioned, fn(array $first, array $second) => $first['position'] <=> $second['position']);
		return array_column($positioned, 'card');
	}

	/**
	 * @return array<int, array{position: int, card: array}>
	 */
	private function HomeShortcuts(HelpNode $module) : array
	{
		$shortcuts = [];
		foreach ($this->VisibleEntries($module) as $entry)
		{
			$document = $this->library->Document($entry);
			if ($document->HomePosition() !== null)
			{
				$url = $this->urls->Page($entry->Path());
				$key = $entry->Path();
				if ($document->HomeSection() != '')
				{
					$url = $this->urls->Section($entry->Path(), $document->HomeSection());
					$key .= '#' . $document->HomeSection();
				}
				$shortcuts[] = ['position' => $document->HomePosition(), 'card' => [
					'key' => $key, 'title' => $document->HomeTitle(), 'summary' => $document->HomeSummary(), 'icon' => $this->Icon($document),
					'url' => $url, 'draft' => $document->IsDraft(),
				]];
			}
		}
		return $shortcuts;
	}

	/**
	 * El índice de temas: los módulos con sus grupos y artículos. Solo se despliega el módulo de la página actual.
	 */
	public function Tree(HelpNode $current) : array
	{
		$currentModule = $this->library->Module($current)->Path();
		$modules = [];
		foreach ($this->library->Modules() as $module)
		{
			if ($this->library->IsVisible($module, $this->audience))
			{
				$document = $this->library->Document($module);
				$indexTitle = $document->Title();
				if (count($module->Children()) > 0)
					$indexTitle = 'Presentación';
				$items = [$this->TreeEntry($module, $indexTitle, $current)];
				$modules[] = [
					'title' => $document->Title(), 'icon' => $this->Icon($document), 'path' => $module->Path(),
					'open' => $module->Path() == $currentModule, 'items' => array_merge($items, $this->TreeItems($module, $current)),
				];
			}
		}
		return $modules;
	}

	public function Article(HelpNode $node) : array
	{
		$document = $this->library->Document($node);
		$module = $this->library->Module($node);
		$values = [
			'path' => $node->Path(),
			'url' => $this->urls->Page($node->Path()),
			'title' => $document->Title(),
			'summary_html' => $this->markup->Inline($document->Summary()),
			'updated' => HelpDate::Long($document->Updated()),
			'draft' => $document->IsDraft(),
			'presentation' => $document->IsPresentation(),
			// La portada de un módulo, que el árbol llama «Presentación».
			'overview' => $node->Path() == $module->Path() && count($module->Children()) > 0,
			'cover' => $this->Cover($node, $document),
			'breadcrumb' => $this->Breadcrumb($node),
			'blocks' => $this->Blocks($node, $document, []),
			'sections' => $this->markup->Sections($document),
			'neighbors' => $this->Neighbors($node),
			'module_title' => $this->library->Document($module)->Title(),
			'module_index' => [],
		];
		if ($document->IsPresentation())
			$values['module_index'] = $this->ModuleIndex($module);
		return $values;
	}

	/** @return array{url: string, width: int, height: int}|null Null si el artículo no tiene portada o esta copia del sitio no tiene sus imágenes. */
	private function Cover(HelpNode $node, HelpDocument $document) : ?array
	{
		if ($document->Cover() == '')
			return null;
		$file = $this->library->ImageFile($node, $document->Cover());
		if (file_exists($file) == false)
			return null;
		$size = getimagesize($file);
		if ($size === false)
			throw new \RuntimeException('La portada ' . $this->library->Relative($file) . ' no es una imagen válida.');
		$url = $this->urls->Image($node->Path(), $document->Cover(), (int)filemtime($file));
		return ['url' => $url, 'width' => $size[0], 'height' => $size[1]];
	}

	/** @param array<string, array{width: int, height: int}> $pendingImages Imágenes del editor aún no guardadas. */
	public function Blocks(HelpNode $node, HelpDocument $document, array $pendingImages) : array
	{
		$blocks = [];
		$index = 0;
		foreach ($document->Blocks() as $block)
		{
			if ($block->IsImage())
				$blocks[] = $this->ImageBlock($node, $block, $pendingImages);
			else
				$blocks[] = ['type' => $block->Type(), 'html' => $this->TextHtml($block, $document, $index)];
			$index++;
		}
		return $blocks;
	}

	/**
	 * La presentación de un módulo muestra sus listas como tarjetas y pasos, y destaca el párrafo inicial.
	 */
	private function TextHtml(HelpBlock $block, HelpDocument $document, int $index) : string
	{
		if ($document->IsPresentation() == false)
			return $this->markup->ToHtml($block->Markdown());
		if ($index == 0)
			return $this->markup->PresentationOpeningHtml($block->Markdown());
		return $this->markup->PresentationHtml($block->Markdown());
	}

	/**
	 * Lo que el editor necesita para trabajar en el navegador: el artículo como datos y las direcciones de sus acciones.
	 */
	public function EditorData(HelpNode $node, HelpDestinations $destinations) : array
	{
		$document = $this->library->Document($node);
		$blocks = [];
		foreach ($document->Blocks() as $block)
			$blocks[] = $block->ToArray();
		$siblings = [];
		$parent = $this->library->Parent($node);
		if ($parent !== null)
		{
			foreach ($parent->Children() as $sibling)
			{
				if ($sibling->Path() != $node->Path())
					$siblings[] = ['slug' => $sibling->Slug(), 'title' => $this->Title($sibling)];
			}
		}
		$destinationList = [];
		foreach ($destinations->Keys() as $key)
		{
			$destinationList[] = ['key' => $key, 'text' => $destinations->Text($key)];
		}
		$pages = [];
		foreach ($this->library->Pages() as $page)
			$pages[] = ['path' => $page->Path(), 'title' => $this->library->Document($page)->Title()];
		return [
			'path' => $node->Path(),
			'kind' => $node->Kind(),
			'file' => $this->library->Relative($node->DocumentFile()),
			'imageFolder' => $this->library->Relative($this->library->ImageFolder($node)),
			'meta' => $document->AllMeta(),
			'blocks' => $blocks,
			'siblings' => $siblings,
			'destinations' => $destinationList,
			'pages' => $pages,
			'urls' => [
				'preview' => $this->urls->Action('preview'),
				'save' => $this->urls->Action('save'),
				'create' => $this->urls->Action('create'),
				'move' => $this->urls->Action('move'),
				'delete' => $this->urls->Action('delete'),
			],
		];
	}

	public function FirstVisibleEntry(HelpNode $group) : ?HelpNode
	{
		foreach ($this->library->Descendants($group) as $node)
		{
			if ($node->IsEntry() && $this->library->IsVisible($node, $this->audience))
				return $node;
		}
		return null;
	}

	/**
	 * @param array<string, array{width: int, height: int}> $pendingImages
	 */
	private function ImageBlock(HelpNode $node, HelpBlock $block, array $pendingImages) : array
	{
		$values = [
			'type' => HelpBlockType::Image, 'file' => $block->File(), 'alt' => $block->Summary(), 'summary' => $block->Summary(),
			'width' => $block->Width(), 'caption_html' => $this->markup->Inline($block->Caption()),
			'captured' => HelpDate::Short($block->Captured()),
			'old' => HelpDate::DaysSince($block->Captured(), $this->now) > self::OldCaptureDays,
			'url' => '', 'pending' => false, 'missing' => false, 'pixel_width' => 0, 'pixel_height' => 0, 'css_variables' => '',
		];
		$file = $this->library->ImageFile($node, $block->File());
		if (isset($pendingImages[$block->File()]))
		{
			$values['pending'] = true;
			$values['pixel_width'] = (int)$pendingImages[$block->File()]['width'];
			$values['pixel_height'] = (int)$pendingImages[$block->File()]['height'];
		}
		else if (file_exists($file))
		{
			$size = getimagesize($file);
			if ($size === false)
				throw new \RuntimeException('La captura ' . $this->library->Relative($file) . ' no es una imagen válida.');
			$values['url'] = $this->urls->Image($node->Path(), $block->File(), (int)filemtime($file));
			$values['pixel_width'] = $size[0];
			$values['pixel_height'] = $size[1];
		}
		else
			$values['missing'] = true;
		$values['css_variables'] = $this->FrameVariables($block, $values['pixel_width'], $values['pixel_height']);
		$values['display_width'] = $this->DisplayWidth($block, $values['pixel_width']);
		return $values;
	}

	/** El ancho máximo en el artículo: el fijado, o el de la zona visible, para que un recorte no se amplíe. */
	private function DisplayWidth(HelpBlock $block, int $pixelWidth) : int
	{
		if ($block->Size() != 0)
			return $block->Size();
		$crop = $block->Crop();
		if ($crop === null)
			return $pixelWidth;
		return (int)round($pixelWidth * $crop->ToValues()[2] / 100);
	}

	/**
	 * Las variables CSS del marco: la proporción visible y, si hay recorte, el desplazamiento de la imagen.
	 */
	private function FrameVariables(HelpBlock $block, int $width, int $height) : string
	{
		if ($width <= 0 || $height <= 0)
			return '--ay-captura-proporcion: 16 / 9;';
		$crop = $block->Crop();
		if ($crop === null)
			return '--ay-captura-proporcion: ' . $width . ' / ' . $height . ';';
		return '--ay-captura-proporcion: ' . number_format($crop->AspectRatio($width, $height), 4, '.', '') . '; ' . $crop->CssVariables();
	}

	private function TreeEntry(HelpNode $node, string $title, HelpNode $current) : array
	{
		$isCurrent = $current->Path() == $node->Path();
		return [
			'kind' => HelpNode::Entry, 'title' => $title, 'url' => $this->urls->Page($node->Path()),
			'current' => $isCurrent, 'draft' => $this->library->Document($node)->IsDraft(), 'items' => [],
		];
	}

	private function TreeItems(HelpNode $parent, HelpNode $current) : array
	{
		$items = [];
		foreach ($parent->Children() as $child)
		{
			if ($this->library->IsVisible($child, $this->audience))
			{
				if ($child->IsGroup())
				{
					$children = $this->TreeItems($child, $current);
					if (count($children) > 0)
						$items[] = ['kind' => HelpNode::Group, 'title' => $this->Title($child), 'url' => '', 'current' => false, 'draft' => $this->library->Document($child)->IsDraft(), 'items' => $children];
				}
				else
					$items[] = $this->TreeEntry($child, $this->Title($child), $current);
			}
		}
		return $items;
	}

	private function Breadcrumb(HelpNode $node) : array
	{
		$steps = [['text' => 'Ayuda', 'url' => $this->urls->Home()]];
		foreach ($this->library->Ancestors($node) as $ancestor)
		{
			$url = '';
			if ($ancestor->IsPage())
				$url = $this->urls->Page($ancestor->Path());
			$steps[] = ['text' => $this->Title($ancestor), 'url' => $url];
		}
		return $steps;
	}

	/** El anterior y el siguiente en el orden del índice de temas, cruzando módulos: es el orden de la lectura continua. */
	private function Neighbors(HelpNode $node) : array
	{
		$pages = [];
		foreach ($this->library->Modules() as $module)
		{
			foreach ($this->library->ModulePages($module) as $page)
			{
				if ($this->library->IsVisible($page, $this->audience))
					$pages[] = $page;
			}
		}
		$neighbors = ['previous' => null, 'next' => null];
		for ($i = 0; $i < count($pages); $i++)
		{
			if ($pages[$i]->Path() == $node->Path())
			{
				if ($i > 0)
					$neighbors['previous'] = ['title' => $this->Title($pages[$i - 1]), 'url' => $this->urls->Page($pages[$i - 1]->Path())];
				if ($i < count($pages) - 1)
					$neighbors['next'] = ['title' => $this->Title($pages[$i + 1]), 'url' => $this->urls->Page($pages[$i + 1]->Path())];
			}
		}
		return $neighbors;
	}

	private function ModuleIndex(HelpNode $module) : array
	{
		$items = [];
		foreach ($this->VisibleEntries($module) as $entry)
		{
			$document = $this->library->Document($entry);
			$items[] = ['title' => $document->Title(), 'summary' => $document->Summary(), 'url' => $this->urls->Page($entry->Path())];
		}
		return $items;
	}

	/**
	 * @return HelpNode[]
	 */
	private function VisibleEntries(HelpNode $module) : array
	{
		$entries = [];
		foreach ($this->library->Descendants($module) as $node)
		{
			if ($node->IsEntry() && $this->library->IsVisible($node, $this->audience))
				$entries[] = $node;
		}
		return $entries;
	}

	private function Title(HelpNode $node) : string
	{
		return $this->library->Document($node)->Title();
	}

	private function Icon(HelpDocument $document) : string
	{
		if ($document->Icon() == '')
			return 'book';
		return $document->Icon();
	}
}
