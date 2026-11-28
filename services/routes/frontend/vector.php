<?php

use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;

use helena\classes\App;
use minga\framework\Context;
use helena\services\frontend as services;
use minga\framework\Params;

// ej. http://mapas/services/frontend/vector/GetMvtTile?l=curvas&x=12&y=62&z=10
App::$app->get('/services/frontend/vector/GetMvtTile', function (Request $request) {
	$controller = new services\VectorService();

	$layer = Params::GetMandatory('l');
	$x = Params::GetIntMandatory('x');
	$y = Params::GetIntMandatory('y');
	$z = (int) Params::GetFloatMandatory('z');

	$result = $controller->GetMvtTile($x, $y, $z, $layer);

	if ($result === null) {
		// Sin contenido: es la convención estándar para "tile vacío" en
		// clientes de vector tiles (Leaflet.VectorGrid, MapLibre, etc.),
		// no hace falta un placeholder como con el PNG transparente del raster.
		return new Response('', 204);
	}

	$isDevMode = Context::Settings()->Debug()->debug;
	$headers = ['Content-Type' => $result['mime']];

	$response = new Response($result['data'], 200, $headers);
	if (!$isDevMode) {
		$response->setSharedMaxAge(31536000);
		$response->headers->addCacheControlDirective('immutable');
	}
	return $response;
});
