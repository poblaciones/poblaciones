<?php

use Symfony\Component\HttpFoundation\Request;

use helena\classes\App;
use helena\classes\Links;
use helena\controllers\frontend as controllers;
use helena\services\content\SiteHost;

// Se carga al final: la ruta general toma todo lo que las demás no reconocieron.

// Las direcciones estables figuran en citas y metadatos: poblaciones.org/@123 y /@b12.
App::$app->get('/@{mapId}', function (Request $request, string $mapId) {
	return App::RedirectKeepingParams(Links::GetMapUrl() . '/' . $mapId);
})->assert('mapId', 'b?[0-9]+');

// El dominio del sitio es de esta instalación: no hace falta pedirle el destino a otro servidor.
$isLocal = App::Settings()->Servers()->IsTransactionServerRequest()
	|| SiteHost::IsSiteRequest(\minga\framework\Request::Host());
if ($isLocal)
	$legacyController = controllers\cLegacyAddress::class;
else
	$legacyController = controllers\cRemoteContent::class;
App::RegisterControllerGet('/{path}', $legacyController)->assert('path', '.+');
