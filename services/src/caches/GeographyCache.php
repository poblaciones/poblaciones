<?php

namespace helena\caches;

use minga\framework\caching\TwoLevelObjectCache;

class GeographyCache extends BaseCache
{
	public static function Cache()
	{
		return new TwoLevelObjectCache("Geographies/Features");
	}
	public static function CreateKey($x, $y, $zoom, $page)
	{
		// El prefijo cambia cuando cambia el contenido de las teselas (v2: areaKm2 en las propiedades).
		$key = 'v2x' . $x . "y" . $y . "z" . $zoom . ($page > 0 ? "p" . $page : "");
		return $key;
	}
}

