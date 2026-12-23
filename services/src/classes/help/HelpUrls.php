<?php

namespace helena\classes\help;

use minga\framework\Str;

/** Las direcciones de la ayuda. Un artículo se publica en `/ayuda/<módulo>/<grupo>/<artículo>`, con los nombres sin el prefijo de orden del disco; las acciones van como parámetro de `/ayuda` (`/ayuda?index`). */
final class HelpUrls
{
	public const BasePath = '/ayuda';
	private const SegmentPattern = '/^[a-z0-9]+(-[a-z0-9]+)*$/';
	private const MaxDepth = 4;

	private string $base;

	/**
	 * @param string $base La dirección de la ayuda tal como se publica (por omisión, `/ayuda`).
	 */
	public function __construct(string $base = self::BasePath)
	{
		$this->base = $base;
	}

	public function Home() : string
	{
		return $this->base;
	}

	public function Page(string $path) : string
	{
		if ($path == '')
			return $this->base;
		return $this->base . '/' . $path;
	}

	public function Section(string $path, string $sectionId) : string
	{
		return $this->Page($path) . '#' . $sectionId;
	}

	/** @param int $version La fecha de modificación del archivo: cambia la dirección cuando se reemplaza la imagen, de modo que el navegador puede guardarla sin volver a pedirla. */
	public function Image(string $path, string $file, int $version) : string
	{
		return $this->base . '?image=' . rawurlencode($path . '/' . $file) . '&v=' . $version;
	}

	public function SearchIndex(int $version) : string
	{
		return $this->base . '?index&v=' . $version;
	}

	public function Goto(string $key) : string
	{
		return $this->base . '?goto=' . rawurlencode($key);
	}

	public function Action(string $action) : string
	{
		return $this->base . '?' . $action;
	}

	/** La ruta del artículo que pide una dirección (`perfiles/preferencias`), vacía para la portada, o null si la dirección no es de la ayuda o tiene una ruta inválida. */
	public function PathOf(string $requestPath) : ?string
	{
		$path = self::WithoutQuery($requestPath);
		if ($path == self::BasePath || $path == self::BasePath . '/')
			return '';
		if (Str::StartsWith($path, self::BasePath . '/') == false)
			return null;
		$relative = trim(substr($path, strlen(self::BasePath) + 1), '/');
		if (self::IsValidPath($relative) == false)
			return null;
		return $relative;
	}

	public static function IsValidPath(string $path) : bool
	{
		$segments = explode('/', $path);
		if (count($segments) > self::MaxDepth)
			return false;
		foreach ($segments as $segment)
		{
			if (preg_match(self::SegmentPattern, $segment) !== 1)
				return false;
		}
		return true;
	}

	private static function WithoutQuery(string $requestPath) : string
	{
		$position = strpos($requestPath, '?');
		if ($position === false)
			return $requestPath;
		return substr($requestPath, 0, $position);
	}
}
