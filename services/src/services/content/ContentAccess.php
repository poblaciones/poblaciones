<?php

namespace helena\services\content;

use helena\classes\App;
use helena\classes\Session;

/** Quién puede ver el sitio público de contenidos. */
class ContentAccess
{
	// Siguen abiertos con el sitio restringido porque no entregan sus páginas: el listado de descargas,
	// el registro de uso (que también envía el mapa) y el catálogo de frases para grabar la voz.
	private const OPEN_SERVICES = [
		'/services/content/downloads',
		'/services/content/RegisterUse',
		'/services/content/GetVoiceCatalog',
	];

	public static function IsOpenToPublic() : bool
	{
		$content = App::Settings()->Content();
		return $content->Enabled && !$content->OnlyForAdministrators;
	}

	public static function IsVisibleToCurrentUser() : bool
	{
		if (self::IsOpenToPublic())
			return true;
		return App::Settings()->Content()->Enabled && Session::IsSiteReader();
	}

	/** Si el pedido es de un servicio que, con el sitio restringido, exige permisos globales. */
	public static function RequiresPermission(string $method, string $path) : bool
	{
		// El navegador envía los OPTIONS de CORS sin la sesión.
		if ($method === 'OPTIONS')
			return false;
		// Las rutas se comparan decodificadas, igual que al resolverlas.
		$path = rawurldecode($path);
		return str_starts_with($path, '/services/content/') && !in_array($path, self::OPEN_SERVICES, true);
	}
}
