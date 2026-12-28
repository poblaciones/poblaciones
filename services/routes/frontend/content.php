<?php

use Symfony\Component\HttpFoundation\Request;

use helena\classes\App;
use helena\classes\Session;
use helena\services\content as services;
use helena\services\content\places;
use minga\framework\Context;
use minga\framework\Params;

$basePath = App::Settings()->Content()->BasePath;

App::$app->get($basePath . '/novedades/rss', function () {
	$siteUrl = App::AbsoluteUrl(App::Settings()->Content()->BasePath);
	$news = (new services\PageService())->GetNews();
	return App::Response(services\NewsFeed::Build('Poblaciones', $siteUrl, $news), 'application/rss+xml; charset=UTF-8');
});

App::Get('/services/content/GetConfiguration', function () {
	$controller = new services\ContentConfigurationService();
	return App::Json($controller->GetConfiguration());
});

App::Get('/services/content/GetVideos', function () {
	$isVertical = null;
	if (Params::Get('vertical') !== null)
		$isVertical = Params::GetBoolMandatory('vertical');
	$controller = new services\VideoService();
	return App::JsonImmutable($controller->GetVideos(Params::Get('type'), Params::Get('topic'), $isVertical,
		intval(Params::Get('offset', 0))));
});

App::Get('/services/content/GetVideo', function () {
	$controller = new services\VideoService();
	return App::JsonImmutable($controller->GetVideo(Params::GetMandatory('slug')));
});

App::Get('/services/content/GetWork', function () {
	$workId = Params::GetIntMandatory('id');
	if ($denied = Session::CheckIsWorkPublicOrAccessible($workId))
		return $denied;
	$controller = new services\WorkPageService();
	return App::Json($controller->GetWork($workId));
});

App::Get('/services/content/GetWorkMetricTable', function () {
	$workId = Params::GetIntMandatory('id');
	if ($denied = Session::CheckIsWorkPublicOrAccessible($workId))
		return $denied;
	$controller = new services\WorkTableService();
	return App::Json($controller->GetWorkMetricTable($workId, Params::GetIntMandatory('metric'), Params::GetInt('version'),
		Params::GetInt('variable')));
});

App::Get('/services/content/GetBoundary', function () {
	$boundaryId = Params::GetIntMandatory('id');
	if ($denied = Session::CheckIsBoundaryPublicOrAccessible($boundaryId))
		return $denied;
	$controller = new services\BoundaryPageService();
	return App::Json($controller->GetBoundary($boundaryId, Params::GetInt('version')));
});

App::Get('/services/content/GetRecent', function () {
	$controller = new services\HomeService();
	return App::JsonImmutable($controller->GetRecent());
});

App::Get('/services/content/GetAuthor', function () {
	$controller = new services\AuthorService();
	return App::JsonImmutable($controller->GetAuthor(Params::GetMandatory('slug')));
});

App::Get('/services/content/GetInstitution', function () {
	$controller = new services\AuthorService();
	return App::JsonImmutable($controller->GetInstitution(Params::GetMandatory('slug')));
});

App::Get('/services/content/Search', function () {
	$controller = new services\ContentSearchService();
	$isSuggestion = Params::Get('suggest') === '1';
	return App::Json($controller->Search(Params::GetMandatory('q'), $isSuggestion));
});

App::Get('/services/content/GetCountryShapes', function () {
	$controller = new places\CountryShapesService();
	return App::JsonImmutable($controller->GetCountryShapes());
});

App::Get('/services/content/GetPlace', function () {
	$controller = new places\PlaceService();
	return App::JsonImmutable($controller->GetPlace(Params::GetIntMandatory('id'), Params::Get('edition')));
});

App::Get('/services/content/GetPlaceList', function () {
	$controller = new places\PlaceListService();
	return App::JsonImmutable($controller->GetPlaceList(Params::GetMandatory('level'), Params::GetIntMandatory('id'),
		Params::Get('edition')));
});

App::Get('/services/content/GetPages', function () {
	$controller = new services\PageService();
	return App::JsonImmutable($controller->GetNews());
});

App::Get('/services/content/GetPage', function () {
	$type = services\PageService::TYPE_TEXT;
	if (Params::Get('type') === services\PageService::TYPE_NEWS)
		$type = services\PageService::TYPE_NEWS;
	$controller = new services\PageService();
	return App::JsonImmutable($controller->GetPage($type, Params::GetMandatory('slug')));
});

App::$app->post('/services/content/RegisterUse', function () {
	if (Context::Settings()->readonlyForMaintenance)
		return App::Json(['Status' => 'OK']);
	$controller = new services\UsageService();
	$controller->RegisterVideoUse(Params::GetIntMandatory('videoId'), Params::GetMandatory('event'),
		floatval(Params::Get('fraction', 0)));
	return App::Json(['Status' => 'OK']);
});

// Si el servidor web publica MediaUrl, estos pedidos no llegan a PHP.
App::$app->get(App::Settings()->Content()->MediaUrl . '/{folder}/{file}', function (Request $request, string $folder, string $file) {
	$relativePath = $folder . '/' . $file;
	$storage = services\MediaStorage::FromProjectStorage();
	if (!services\MediaStorage::IsValidPath($relativePath) || !is_file($storage->FullPath($relativePath)))
		return App::NotFoundResponse();
	// Los encabezados se leen del pedido original: la copia del router no los conserva.
	$fileRequest = services\MediaRange::Limit(Request::createFromGlobals());
	return App::$app->sendFile($storage->FullPath($relativePath))->prepare($fileRequest);
});
