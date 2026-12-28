<?php

use Symfony\Component\HttpFoundation\Request;

use minga\framework\Str;
use helena\controllers\frontend as controllers;
use helena\classes\App;
use helena\classes\Links;
use helena\services\mcp\McpRateLimiter;

// En un host mcp.* la raíz es del conector (routes/api/mcp.php): no se la redirige al mapa.
if (!McpRateLimiter::IsMcpHost(\minga\framework\Request::Host())) {
	App::$app->get('/', function (Request $request) {
		if (Str::StartsWith(\minga\framework\Request::Host(), 'ayuda.'))
			return App::Redirect('/ayuda');
		return App::RedirectKeepingParams(Links::GetMapUrl());
	});
}

App::$app->post('/', function (Request $request) {
	return App::NotFoundResponse();
});

// MAPA
App::RegisterControllerGet('/datasets', controllers\cDatasets::class);

App::RegisterControllerGet('/services/content/downloads', controllers\cDownloads::class);

$mapRegisterd = false;
if (App::Settings()->Servers()->IsMainServerRequest()) {
	require_once('frontend/mainServer.php');
	if (!App::Settings()->Servers()->IsTransactionServerRequest())
	{
		require_once('frontend/remoteCrawler.php');
		App::RegisterControllerGet('/map/{any}', controllers\cRemoteMap::class)->assert("any", ".*");
		App::RegisterControllerGet('/map', controllers\cRemoteMap::class);
		App::RegisterControllerGet('/map/', controllers\cRemoteMap::class);
		if (App::Settings()->Map()->UsePivot)
		{
			App::RegisterControllerGet('/table/{any}', controllers\cRemoteTable::class)->assert("any", ".*");
			App::RegisterControllerGet('/table', controllers\cRemoteTable::class);
			App::RegisterControllerGet('/table/', controllers\cRemoteTable::class);
		}
		$mapRegisterd = true;
	}
}
if (!$mapRegisterd)
{
	App::RegisterControllerGet('/map', controllers\cMap::class);
	App::RegisterControllerGet('/map/', controllers\cMap::class);

	// TABLA
	if (App::Settings()->Map()->UsePivot)
	{
		App::RegisterControllerGet('/table', controllers\cTable::class);
		App::RegisterControllerGet('/table/', controllers\cTable::class);
	}
}

require_once('frontend/metadata.php');

// CONTENIDOS
if (App::Settings()->Content()->Enabled) {
	if (App::Settings()->Servers()->IsTransactionServerRequest())
	{
		// Sus rutas van antes que la general de {path}.
		require_once('frontend/content.php');
		$contentController = controllers\cContent::class;
	}
	else
	{
		$contentController = controllers\cRemoteContent::class;
		require_once('frontend/contentMedia.php');
	}
	$contentBasePath = App::Settings()->Content()->BasePath;
	App::RegisterControllerGet($contentBasePath, $contentController);
	App::RegisterControllerGet($contentBasePath . '/{path}', $contentController)->assert('path', '.*');
}

if (App::Settings()->Servers()->IsTransactionServerRequest()) {
	App::RegisterControllerGet('/map/{any}', controllers\cMap::class)->assert("any", ".*");
	if (App::Settings()->Map()->UsePivot)
	{
		App::RegisterControllerGet('/table/{any}', controllers\cTable::class)->assert("any", ".*");
		require_once('frontend/table.php');
	}
	require_once('frontend/map.php');
	require_once('frontend/boundary.php');
	require_once('frontend/clipping.php');
	require_once('frontend/raster.php');
	require_once('frontend/vector.php');
	require_once('frontend/session.php');
	require_once('frontend/suggestions.php');
	require_once('frontend/crawler.php');
	require_once('frontend/metric.php');
	require_once('frontend/work.php');
	require_once('frontend/annotations.php');
	require_once('frontend/mcp.php');

	require_once('frontend/authentication.php');
}
App::$app->get('/robots.txt', function(Request $request) {
	$allowed = "Allow: /ayuda\nAllow: /static/\n";
	if (App::Settings()->Content()->Enabled)
		$allowed .= "Allow: " . App::Settings()->Content()->BasePath . "\n";
	return "User-agent: *\n" . $allowed . "Disallow: /";
});

// La ayuda. El alias ayuda.* es optativo: la dirección de siempre es /ayuda.
App::RegisterControllerGetPost('/ayuda', helena\controllers\help\cHelp::class);
App::RegisterControllerGet('/ayuda/', helena\controllers\help\cHelp::class);
App::$app->get('/ayuda/{path}', function (Request $request) {
	$controller = new helena\controllers\help\cHelp();
	return $controller->Show();
})->assert('path', '.*');
App::$app->get('/services/help/RequestEdit', function (Request $request) {
	return helena\controllers\help\cHelpPass::RequestEdit();
});
App::$app->get('/services/help/VerifyToken', function (Request $request) {
	return helena\controllers\help\cHelpPass::VerifyToken();
});


