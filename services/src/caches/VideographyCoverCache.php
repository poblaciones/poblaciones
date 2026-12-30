<?php

namespace helena\caches;

use minga\framework\caching\TwoLevelStringCache;

/** Imágenes de las carátulas de videografías, generadas desde studio. La clave es la huella del guion. */
class VideographyCoverCache extends BaseCache
{
	public static function Cache()
	{
		return new TwoLevelStringCache('Videographies/Covers');
	}
}
