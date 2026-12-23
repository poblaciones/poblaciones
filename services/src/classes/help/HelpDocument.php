<?php

namespace helena\classes\help;

use minga\framework\PublicException;

/** Un artículo de `help/entries` (formato en `help/pautas_ayuda.md`). Inmutable. */
final class HelpDocument
{
	public const StatusPublished = 'published';
	public const StatusDraft = 'draft';
	public const LayoutPresentation = 'presentation';
	public const HomeHidden = 'no';

	private const MetaOrder = ['title', 'summary', 'keywords', 'icon', 'cover', 'home', 'homeTitle', 'homeSummary', 'homeSection', 'goto', 'status', 'updated', 'layout', 'code'];

	/** @var array<string, string> */
	private array $meta;
	/** @var HelpBlock[] */
	private array $blocks;

	/** @param array<string, string> $meta
	 * @param HelpBlock[] $blocks */
	private function __construct(array $meta, array $blocks)
	{
		$this->meta = $meta;
		$this->blocks = $blocks;
	}

	/** @param array<string, string> $meta
	 * @param HelpBlock[] $blocks */
	public static function Create(array $meta, array $blocks) : HelpDocument
	{
		$clean = [];
		foreach ($meta as $key => $value)
		{
			$key = trim((string)$key);
			if (preg_match('/^[a-z][a-zA-Z]*$/', $key) !== 1)
				throw new PublicException('El dato «' . $key . '» del artículo no tiene un nombre válido.');
			$clean[$key] = trim(preg_replace('/\s+/u', ' ', (string)$value));
		}
		$document = new HelpDocument($clean, array_values($blocks));
		$document->Validate();
		return $document;
	}

	public static function Parse(string $source) : HelpDocument
	{
		$reader = new HelpSourceReader($source);
		return self::Create($reader->Meta(), $reader->Blocks());
	}

	public function ToSource() : string
	{
		$source = "---\n";
		foreach ($this->OrderedMeta() as $key => $value)
		{
			if ($value != '')
				$source .= $key . ': ' . $value . "\n";
		}
		$source .= "---\n";
		$parts = [];
		foreach ($this->blocks as $block)
			$parts[] = self::BlockSource($block);
		return $source . "\n" . implode("\n\n", $parts) . "\n";
	}

	public function Title() : string
	{
		return $this->Meta('title');
	}

	public function Summary() : string
	{
		return $this->Meta('summary');
	}

	public function Keywords() : string
	{
		return $this->Meta('keywords');
	}

	public function Icon() : string
	{
		return $this->Meta('icon');
	}

	/** La imagen que encabeza el artículo, sobre el título (dato `cover`). */
	public function Cover() : string
	{
		return $this->Meta('cover');
	}

	/** Orden de la ficha propia en la portada (dato `home`), o null si no la pide. */
	public function HomePosition() : ?int
	{
		if ($this->Meta('home') == '' || $this->IsHiddenFromHome())
			return null;
		return (int)$this->Meta('home');
	}

	/**
	 * Un módulo con `home: no` no tiene ficha en la portada (sus artículos siguen en el índice y en el buscador).
	 */
	public function IsHiddenFromHome() : bool
	{
		return $this->Meta('home') == self::HomeHidden;
	}

	/**
	 * El título de su ficha en la portada: el propio (dato `homeTitle`) o el del artículo.
	 */
	public function HomeTitle() : string
	{
		if ($this->Meta('homeTitle') != '')
			return $this->Meta('homeTitle');
		return $this->Title();
	}

	/**
	 * El texto de su ficha en la portada: el propio (dato `homeSummary`) o el resumen del artículo.
	 */
	public function HomeSummary() : string
	{
		if ($this->Meta('homeSummary') != '')
			return $this->Meta('homeSummary');
		return $this->Summary();
	}

	/**
	 * La sección del artículo a la que lleva su ficha (dato `homeSection`), vacía si lleva al comienzo.
	 */
	public function HomeSection() : string
	{
		return $this->Meta('homeSection');
	}

	public function GotoKey() : string
	{
		return $this->Meta('goto');
	}

	public function IsDraft() : bool
	{
		return $this->Meta('status') == self::StatusDraft;
	}

	public function Updated() : string
	{
		return $this->Meta('updated');
	}

	public function IsPresentation() : bool
	{
		return $this->Meta('layout') == self::LayoutPresentation;
	}

	/** @return string[] Rutas del código que el artículo describe (dato `code`). */
	public function CodePaths() : array
	{
		return self::SplitList($this->Meta('code'));
	}

	/**
	 * @return array<string, string>
	 */
	public function AllMeta() : array
	{
		return $this->OrderedMeta();
	}

	/**
	 * @return HelpBlock[]
	 */
	public function Blocks() : array
	{
		return $this->blocks;
	}

	/** @return string[] Archivos de la portada y de las capturas que el artículo usa. */
	public function ImageFiles() : array
	{
		$files = [];
		if ($this->Cover() != '')
			$files[] = $this->Cover();
		foreach ($this->blocks as $block)
		{
			if ($block->IsImage())
				$files[] = $block->File();
		}
		return $files;
	}

	public function WithUpdated(string $date) : HelpDocument
	{
		$meta = $this->meta;
		$meta['updated'] = $date;
		return self::Create($meta, $this->blocks);
	}

	public function Meta(string $key) : string
	{
		if (isset($this->meta[$key]) == false)
			return '';
		return $this->meta[$key];
	}

	private function Validate() : void
	{
		if ($this->Title() == '')
			throw new PublicException('El artículo no tiene título (dato «title»).');
		if ($this->Cover() != '' && HelpBlock::IsImageFileName($this->Cover()) == false)
			throw new PublicException('El nombre de la portada «' . $this->Cover() . '» no es válido.');
		$status = $this->Meta('status');
		if ($status != '' && $status != self::StatusPublished && $status != self::StatusDraft)
			throw new PublicException('El estado «' . $status . '» no existe: debe ser published o draft.');
		if ($this->Updated() != '' && HelpDate::IsValid($this->Updated()) == false)
			throw new PublicException('La fecha de actualización «' . $this->Updated() . '» debe tener la forma AAAA-MM-DD.');
		if ($this->Meta('home') != '' && $this->IsHiddenFromHome() == false && preg_match('/^\d+$/', $this->Meta('home')) !== 1)
			throw new PublicException('El lugar en la portada «' . $this->Meta('home') . '» (dato «home») debe ser un número o «no».');
	}

	/**
	 * @return array<string, string>
	 */
	private function OrderedMeta() : array
	{
		$ordered = [];
		foreach (self::MetaOrder as $key)
		{
			if (isset($this->meta[$key]))
				$ordered[$key] = $this->meta[$key];
		}
		foreach ($this->meta as $key => $value)
		{
			if (isset($ordered[$key]) == false)
				$ordered[$key] = $value;
		}
		return $ordered;
	}

	private static function BlockSource(HelpBlock $block) : string
	{
		if ($block->IsNotice())
			return '::: ' . $block->Type() . "\n" . $block->Markdown() . "\n:::";
		if ($block->IsText())
			return $block->Markdown();

		$source = '::: image ' . $block->File() . "\nsummary: " . $block->Summary() . "\n";
		if ($block->Captured() != '')
			$source .= 'captured: ' . $block->Captured() . "\n";
		if ($block->Width() != 100)
			$source .= 'width: ' . $block->Width() . "\n";
		if ($block->Size() != 0)
			$source .= 'size: ' . $block->Size() . "\n";
		if ($block->Crop() !== null)
			$source .= 'crop: ' . $block->Crop()->ToText() . "\n";
		if ($block->Caption() != '')
			$source .= 'caption: ' . $block->Caption() . "\n";
		return $source . ':::';
	}

	/**
	 * @return string[]
	 */
	private static function SplitList(string $text) : array
	{
		$items = [];
		foreach (explode(',', $text) as $item)
		{
			if (trim($item) != '')
				$items[] = trim($item);
		}
		return $items;
	}
}
