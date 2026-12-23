<?php

namespace helena\classes\help;

use minga\framework\PublicException;
use minga\framework\Str;

/** Lee el texto de un artículo de la ayuda: el encabezado de metadatos y la sucesión de bloques. El texto se corta en un bloque nuevo en cada subtítulo «## » y en cada bloque «:::», para que el editor ofrezca tramos cortos. */
final class HelpSourceReader
{
	private const ImageKeys = ['summary', 'captured', 'width', 'size', 'crop', 'caption'];

	/** @var string[] */
	private array $lines;
	private int $index = 0;
	/** @var array<string, string> */
	private array $meta = [];
	/** @var HelpBlock[] */
	private array $blocks = [];
	/** @var string[] */
	private array $pendingText = [];

	public function __construct(string $source)
	{
		$this->lines = explode("\n", str_replace("\r", '', $source));
		$this->ReadMeta();
		$this->ReadBody();
	}

	/**
	 * @return array<string, string>
	 */
	public function Meta() : array
	{
		return $this->meta;
	}

	/**
	 * @return HelpBlock[]
	 */
	public function Blocks() : array
	{
		return $this->blocks;
	}

	private function ReadMeta() : void
	{
		if (count($this->lines) == 0 || $this->lines[0] != '---')
			return;
		$this->index = 1;
		while ($this->index < count($this->lines) && $this->lines[$this->index] != '---')
		{
			$pair = self::SplitPair($this->lines[$this->index]);
			if ($pair !== null)
				$this->meta[$pair[0]] = $pair[1];
			$this->index++;
		}
		if ($this->index >= count($this->lines))
			throw new PublicException('El encabezado del artículo no se cierra con una línea «---».');
		$this->index++;
	}

	private function ReadBody() : void
	{
		while ($this->index < count($this->lines))
		{
			$line = $this->lines[$this->index];
			if (Str::StartsWith($line, ':::') && trim($line) != ':::')
			{
				$this->FlushText();
				$this->ReadDirective($line);
			}
			else
			{
				if (Str::StartsWith($line, '## '))
					$this->FlushText();
				$this->pendingText[] = $line;
			}
			$this->index++;
		}
		$this->FlushText();
	}

	private function FlushText() : void
	{
		$markdown = trim(implode("\n", $this->pendingText));
		if ($markdown != '')
			$this->blocks[] = HelpBlock::Text($markdown);
		$this->pendingText = [];
	}

	private function ReadDirective(string $opening) : void
	{
		$line = $this->index + 1;
		$header = preg_split('/\s+/', trim(substr($opening, 3)));
		$content = [];
		$this->index++;
		while ($this->index < count($this->lines) && trim($this->lines[$this->index]) != ':::')
		{
			$content[] = $this->lines[$this->index];
			$this->index++;
		}
		if ($this->index >= count($this->lines))
			throw new PublicException('El bloque «' . trim($opening) . '» (línea ' . $line . ') no se cierra con «:::».');

		$kind = $header[0];
		if (HelpBlockType::IsNotice($kind))
			$this->blocks[] = HelpBlock::Notice($kind, implode("\n", $content));
		else if ($kind == HelpBlockType::Image)
			$this->blocks[] = $this->Image($header, $content, $line);
		else
			throw new PublicException('El bloque «::: ' . $kind . '» (línea ' . $line . ') no existe: se admiten image, note y warning.');
	}

	/** @param string[] $header
	 * @param string[] $content */
	private function Image(array $header, array $content, int $line) : HelpBlock
	{
		if (count($header) < 2)
			throw new PublicException('La captura de la línea ' . $line . ' no indica el archivo («::: image archivo.png»).');
		$values = [];
		foreach ($content as $row)
		{
			$pair = self::SplitPair($row);
			if ($pair !== null)
			{
				if (in_array($pair[0], self::ImageKeys) == false)
					throw new PublicException('La captura de la línea ' . $line . ' tiene un dato desconocido: «' . $pair[0] . '».');
				$values[$pair[0]] = $pair[1];
			}
		}
		$block = HelpBlock::Image($header[1], $values['summary'] ?? '', $values['captured'] ?? '')->WithCaption($values['caption'] ?? '');
		if (isset($values['width']))
			$block = $block->WithWidth((int)$values['width']);
		if (isset($values['size']))
			$block = $block->WithSize((int)$values['size']);
		if (isset($values['crop']))
			$block = $block->WithCrop(HelpCrop::FromText($values['crop']));
		return $block;
	}

	/**
	 * @return string[]|null La clave y el valor de una línea «clave: valor».
	 */
	private static function SplitPair(string $line) : ?array
	{
		$position = strpos($line, ':');
		if ($position === false || $position < 1)
			return null;
		return [trim(substr($line, 0, $position)), trim(substr($line, $position + 1))];
	}
}
