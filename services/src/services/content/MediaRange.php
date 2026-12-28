<?php

namespace helena\services\content;

use Symfony\Component\HttpFoundation\Request;

class MediaRange
{
	private const MAX_BYTES = 4 * 1024 * 1024;

	/** Un pedido «desde aquí hasta el final» se responde por tramos, para no dejar ocupado a PHP mientras se reproduce. */
	public static function Limit(Request $request) : Request
	{
		if (preg_match('/^bytes=(\d+)-$/', (string) $request->headers->get('Range'), $matches) === 1) {
			$start = intval($matches[1]);
			$request->headers->set('Range', 'bytes=' . $start . '-' . ($start + self::MAX_BYTES - 1));
		}
		return $request;
	}
}
