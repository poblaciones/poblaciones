<?php

namespace helena\services\content;

use helena\classes\App;

/** Reconoce los pedidos que llegan por el dominio del sitio, cuando es distinto del de la aplicación. */
class SiteHost
{
	public static function IsSiteRequest(string $requestHost) : bool
	{
		$servers = App::Settings()->Servers();
		return self::Matches($requestHost, $servers->Home()->publicUrl, $servers->Main()->publicUrl);
	}

	public static function Matches(string $requestHost, string $siteUrl, string $applicationUrl) : bool
	{
		$siteHost = strtolower((string) parse_url($siteUrl, PHP_URL_HOST));
		$applicationHost = strtolower((string) parse_url($applicationUrl, PHP_URL_HOST));
		if ($siteHost === $applicationHost)
			return false;
		return strtolower((string) parse_url('//' . $requestHost, PHP_URL_HOST)) === $siteHost;
	}
}
