<?php

namespace helena\services\content\videographies;

use helena\caches\VideographyCoverCache;
use minga\framework\caching\TwoLevelStringCache;
use minga\framework\Context;
use minga\framework\PublicException;
use minga\framework\settings\CacheSettings;

/** Carátulas ya dibujadas. Como se identifican por la huella del guion, una videografía que cambia
 *  (por sus cifras, el nombre del lugar, un texto o una plantilla) deja de usar la anterior. */
class CoverImages
{
	// El doble del mayor tamaño en que se muestran (225 × 400), para pantallas de alta densidad.
	public const WIDTH = 450;
	public const HEIGHT = 800;
	public const MAXIMUM_BYTES = 300000;

	private TwoLevelStringCache $cache;

	public function __construct(?TwoLevelStringCache $cache = null)
	{
		if ($cache === null)
			$cache = VideographyCoverCache::Cache();
		$this->cache = $cache;
	}

	/** Sin caché habilitada no hay dónde guardarlas. */
	public function CanStore() : bool
	{
		return Context::Settings()->Cache()->Enabled === CacheSettings::Enabled;
	}

	/** El contenido de la imagen, o nulo si todavía no se generó. */
	public function Find(string $hash) : ?string
	{
		$image = null;
		if (!$this->cache->HasData(self::Partition($hash), $hash, $image))
			return null;
		return $image;
	}

	public function Has(string $hash) : bool
	{
		return $this->Find($hash) !== null;
	}

	/** La imagen llega del navegador: solo se acepta un JPEG de la medida y el peso esperados. */
	public function Store(string $hash, string $image) : void
	{
		if (strlen($image) > self::MAXIMUM_BYTES)
			throw new PublicException('La carátula pesa más de lo permitido.');
		$size = getimagesizefromstring($image);
		if ($size === false || $size[2] !== IMAGETYPE_JPEG || $size[0] !== self::WIDTH || $size[1] !== self::HEIGHT)
			throw new PublicException('La carátula no tiene el formato esperado.');
		$this->cache->PutData(self::Partition($hash), $hash, $image);
	}

	public function Clear() : void
	{
		$this->cache->Clear();
	}

	/** Reparte las carátulas en dieciséis archivos, para que ninguno crezca demasiado. */
	private static function Partition(string $hash) : string
	{
		return substr($hash, 0, 1);
	}
}
