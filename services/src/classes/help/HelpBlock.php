<?php

namespace helena\classes\help;

use minga\framework\PublicException;

/** Un bloque de un artículo: texto, nota, advertencia o captura. Inmutable. */
final class HelpBlock
{
	private const ImageFilePattern = '/^[a-z0-9][a-z0-9-]*\.(png|jpg|jpeg|webp)$/';
	private const MinimumWidth = 10;
	private const MinimumSize = 80;
	private const MaximumSize = 2000;

	private string $type;
	private string $markdown = '';
	private string $file = '';
	private string $summary = '';
	private string $captured = '';
	private int $width = 100;
	private int $size = 0;
	private ?HelpCrop $crop = null;
	private string $caption = '';

	private function __construct(string $type)
	{
		$this->type = $type;
	}

	public static function Text(string $markdown) : HelpBlock
	{
		$block = new HelpBlock(HelpBlockType::Text);
		$block->markdown = trim($markdown);
		return $block;
	}

	/**
	 * Una nota (`note`) o una advertencia (`warning`).
	 */
	public static function Notice(string $type, string $markdown) : HelpBlock
	{
		if (HelpBlockType::IsNotice($type) == false)
			throw new PublicException('El tipo de aviso «' . $type . '» no existe: debe ser note o warning.');
		$block = new HelpBlock($type);
		$block->markdown = trim($markdown);
		return $block;
	}

	/** @param string $captured La fecha de la captura, AAAA-MM-DD. */
	public static function Image(string $file, string $summary, string $captured) : HelpBlock
	{
		if (self::IsImageFileName($file) == false)
			throw new PublicException('El nombre de imagen «' . $file . '» no es válido: minúsculas, números y guiones, con extensión png, jpg o webp.');
		if ($captured != '' && HelpDate::IsValid($captured) == false)
			throw new PublicException('La fecha de la captura «' . $captured . '» debe tener la forma AAAA-MM-DD.');
		$block = new HelpBlock(HelpBlockType::Image);
		$block->file = $file;
		$block->summary = self::SingleLine($summary);
		$block->captured = $captured;
		return $block;
	}

	public static function IsImageFileName(string $file) : bool
	{
		return preg_match(self::ImageFilePattern, $file) === 1;
	}

	public function WithWidth(int $width) : HelpBlock
	{
		if ($width < self::MinimumWidth || $width > 100)
			throw new PublicException('El ancho de una captura va de ' . self::MinimumWidth . ' a 100 %.');
		$block = clone $this;
		$block->width = $width;
		return $block;
	}

	/** El ancho fijo en píxeles con que se muestra; 0 deja el que le toca por sus medidas. */
	public function WithSize(int $size) : HelpBlock
	{
		if ($size != 0 && ($size < self::MinimumSize || $size > self::MaximumSize))
			throw new PublicException('El tamaño fijo de una captura va de ' . self::MinimumSize . ' a ' . self::MaximumSize . ' píxeles.');
		$block = clone $this;
		$block->size = $size;
		return $block;
	}

	/**
	 * La imagen completa equivale a no recortar.
	 */
	public function WithCrop(HelpCrop $crop) : HelpBlock
	{
		$block = clone $this;
		$block->crop = null;
		if ($crop->IsWholeImage() == false)
			$block->crop = $crop;
		return $block;
	}

	public function WithCaption(string $caption) : HelpBlock
	{
		$block = clone $this;
		$block->caption = self::SingleLine($caption);
		return $block;
	}

	/**
	 * Un bloque tal como lo envía el editor (`ToArray`).
	 */
	public static function FromArray(array $values) : HelpBlock
	{
		$type = (string)($values['type'] ?? '');
		if ($type == HelpBlockType::Text)
			return self::Text((string)($values['markdown'] ?? ''));
		if (HelpBlockType::IsNotice($type))
			return self::Notice($type, (string)($values['markdown'] ?? ''));
		if ($type != HelpBlockType::Image)
			throw new PublicException('El tipo de bloque «' . $type . '» no existe.');
		$block = self::Image((string)($values['file'] ?? ''), (string)($values['summary'] ?? ''), (string)($values['captured'] ?? ''))
			->WithWidth((int)($values['width'] ?? 100))
			->WithSize((int)($values['size'] ?? 0))->WithCaption((string)($values['caption'] ?? ''));
		if (isset($values['crop']) && is_array($values['crop']))
			$block = $block->WithCrop(HelpCrop::FromValues($values['crop']));
		return $block;
	}

	public function ToArray() : array
	{
		if ($this->type != HelpBlockType::Image)
			return ['type' => $this->type, 'markdown' => $this->markdown];
		$crop = null;
		if ($this->crop !== null)
			$crop = $this->crop->ToValues();
		return [
			'type' => $this->type, 'file' => $this->file, 'summary' => $this->summary, 'captured' => $this->captured,
			'width' => $this->width, 'size' => $this->size, 'crop' => $crop, 'caption' => $this->caption,
		];
	}

	public function Type() : string
	{
		return $this->type;
	}

	public function IsText() : bool
	{
		return $this->type == HelpBlockType::Text;
	}

	public function IsImage() : bool
	{
		return $this->type == HelpBlockType::Image;
	}

	public function IsNotice() : bool
	{
		return HelpBlockType::IsNotice($this->type);
	}

	public function Markdown() : string
	{
		return $this->markdown;
	}

	public function File() : string
	{
		return $this->file;
	}

	public function Summary() : string
	{
		return $this->summary;
	}

	public function Captured() : string
	{
		return $this->captured;
	}

	public function Width() : int
	{
		return $this->width;
	}

	public function Size() : int
	{
		return $this->size;
	}

	public function Crop() : ?HelpCrop
	{
		return $this->crop;
	}

	public function Caption() : string
	{
		return $this->caption;
	}

	private static function SingleLine(string $text) : string
	{
		return trim(preg_replace('/\s+/u', ' ', $text));
	}
}
