<?php

namespace helena\classes\help;

use minga\framework\PublicException;

/**
 * Zona visible de una captura, en porcentajes enteros de la imagen. Puede salir de sus bordes, y lo que queda afuera se
 * ve blanco. No modifica el archivo.
 */
final class HelpCrop
{
	private const MinimumSize = 5;
	// Coincide con CROP_MARGIN de capture_crop.js.
	private const Margin = 25;

	private int $x;
	private int $y;
	private int $width;
	private int $height;

	private function __construct(int $x, int $y, int $width, int $height)
	{
		$this->x = $x;
		$this->y = $y;
		$this->width = $width;
		$this->height = $height;
	}

	/**
	 * @param array<int|string> $values x, y, ancho y alto; llegan como texto o como números.
	 */
	public static function FromValues(array $values) : HelpCrop
	{
		if (count($values) != 4)
			throw new PublicException('El recorte debe tener cuatro valores: x, y, ancho y alto.');
		$numbers = [];
		foreach ($values as $value)
		{
			if (is_numeric($value) == false)
				throw new PublicException('El recorte solo admite números enteros.');
			$numbers[] = (int)round((float)$value);
		}
		$crop = new HelpCrop($numbers[0], $numbers[1], $numbers[2], $numbers[3]);
		$crop->Validate();
		return $crop;
	}

	/**
	 * El texto del artículo: «22 6 78 66».
	 */
	public static function FromText(string $text) : HelpCrop
	{
		$values = preg_split('/\s+/', trim($text));
		if ($values === false)
			throw new PublicException('No se pudo leer el recorte «' . $text . '».');
		return self::FromValues($values);
	}

	public function ToText() : string
	{
		return $this->x . ' ' . $this->y . ' ' . $this->width . ' ' . $this->height;
	}

	/**
	 * @return int[]
	 */
	public function ToValues() : array
	{
		return [$this->x, $this->y, $this->width, $this->height];
	}

	public function IsWholeImage() : bool
	{
		return $this->x == 0 && $this->y == 0 && $this->width == 100 && $this->height == 100;
	}

	/**
	 * La proporción de la zona visible de una imagen de esas medidas, para reservar su espacio antes de cargarla.
	 */
	public function AspectRatio(int $imageWidth, int $imageHeight) : float
	{
		return ($imageWidth * $this->width) / ($imageHeight * $this->height);
	}

	/**
	 * Las variables CSS que desplazan y amplían la imagen dentro de su marco (`ay-captura__marco`).
	 */
	public function CssVariables() : string
	{
		return '--ay-recorte-x: ' . self::Fraction($this->x) . '; --ay-recorte-y: ' . self::Fraction($this->y)
			. '; --ay-recorte-w: ' . self::Fraction($this->width) . '; --ay-recorte-h: ' . self::Fraction($this->height) . ';';
	}

	private static function Fraction(int $percentage) : string
	{
		return rtrim(rtrim(number_format($percentage / 100, 2, '.', ''), '0'), '.');
	}

	private function Validate() : void
	{
		if ($this->width < self::MinimumSize || $this->height < self::MinimumSize)
			throw new PublicException('El recorte debe medir al menos ' . self::MinimumSize . ' % de ancho y de alto.');
		$lowestEdge = -self::Margin;
		$highestEdge = 100 + self::Margin;
		if ($this->x < $lowestEdge || $this->y < $lowestEdge || $this->x + $this->width > $highestEdge || $this->y + $this->height > $highestEdge)
			throw new PublicException('El recorte puede salir de la imagen hasta un ' . self::Margin . ' % de su tamaño por lado.');
	}
}
