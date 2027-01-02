<?php

use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;

use helena\classes\App;
use helena\classes\Session;
use helena\services\content as services;
use helena\services\content\places;
use minga\framework\Context;
use minga\framework\Params;
use minga\framework\PublicException;

$basePath = App::Settings()->Content()->BasePath;

if (App::Settings()->Content()->OnlyForAdministrators)
{
	App::$app->before(function (Request $request) {
		if (services\ContentAccess::RequiresPermission($request->getMethod(), $request->getPathInfo()) && !Session::IsSiteReader())
			return new Response('', 403);
	});
}
else
{
	App::$app->get($basePath . '/novedades/rss', function () {
		$siteUrl = App::AbsoluteUrl(App::Settings()->Content()->BasePath);
		$news = (new services\PageService())->GetNews();
		return App::Response(services\NewsFeed::Build('Poblaciones', $siteUrl, $news), 'application/rss+xml; charset=UTF-8');
	});

	App::$app->get($basePath . '/sitemap.xml', function () {
		$siteUrl = App::AbsoluteUrl(App::Settings()->Content()->BasePath);
		$service = new services\SiteMapService();
		return App::Response($service->BuildIndex($siteUrl), 'application/xml; charset=UTF-8');
	});

	App::$app->get($basePath . '/sitemap-{section}.xml', function (Request $request, string $section) {
		$siteUrl = App::AbsoluteUrl(App::Settings()->Content()->BasePath);
		$xml = (new services\SiteMapService())->BuildSection($section, $siteUrl);
		if ($xml === null)
			return App::NotFoundResponse();
		return App::Response($xml, 'application/xml; charset=UTF-8');
	});
}

App::Get('/services/content/GetContactForm', function () {
	$controller = new services\ContactService();
	return App::Json($controller->GetForm());
});

App::Post('/services/content/SendContactMessage', function () {
	$controller = new services\ContactService();
	$controller->Send(Params::GetMandatory('name'), Params::GetMandatory('email'), Params::GetMandatory('message'),
		Params::GetMandatory('answer'));
	return App::Json(['Sent' => true]);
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
		Params::GetInt('variable'), Params::GetInt('place')));
});

App::Get('/services/content/GetBoundary', function () {
	$boundaryId = Params::GetIntMandatory('id');
	if ($denied = Session::CheckIsBoundaryPublicOrAccessible($boundaryId))
		return $denied;
	$controller = new services\BoundaryPageService();
	return App::Json($controller->GetBoundary($boundaryId, Params::GetInt('version')));
});

App::Get('/services/content/GetTopicWorks', function () {
	$controller = new services\HomeService();
	return App::JsonImmutable($controller->GetTopicWorks(Params::GetMandatory('topic'), intval(Params::Get('offset', 0))));
});

App::Get('/services/content/GetRecent', function () {
	$controller = new services\HomeService();
	return App::JsonImmutable($controller->GetRecent());
});

App::Get('/services/content/GetSlides', function () {
	$controller = new services\slides\SlideService();
	return App::Json($controller->GetDaySlides(Params::Get('next') === '1'));
});

App::Get('/services/content/GetSlide', function () {
	$controller = new services\slides\SlideService();
	return App::Json($controller->GetSlide(Params::GetIntMandatory('id')));
});

App::Get('/services/content/GetTimeline', function () {
	$controller = new services\TimelineService();
	return App::JsonImmutable($controller->GetTimeline());
});

App::Get('/services/content/GetVideographyScript', function () {
	$controller = new services\VideographyService();
	$response = $controller->GetScript(Params::GetIntMandatory('id'), Params::GetMandatory('topic'));
	// La dirección con la huella del guion siempre devuelve lo mismo.
	if ($response['Script'] !== null && Params::Get('h') === $response['Script']['huella'])
		return App::JsonImmutable($response);
	return App::Json($response);
});

App::Get('/services/content/GetPlaceVideographies', function () {
	$controller = new services\VideographyService();
	return App::Json($controller->GetPlaceVideographies(Params::GetIntMandatory('id')));
});

App::Get('/services/content/GetVideographyCovers', function () {
	$controller = new services\VideographyService();
	return App::Json($controller->GetCovers(Params::GetMandatory('items'), Params::Get('draw') === '1'));
});

App::Get('/services/content/GetCoverImages', function () {
	$controller = new services\VideographyService();
	$response = $controller->GetCoverImages(Params::GetMandatory('items'));
	// Si falta alguna no se guarda en el navegador, para que aparezca cuando se genere.
	if ($response['IsComplete'])
		return App::JsonImmutable($response);
	return App::Json($response);
});

App::Get('/services/content/GetDailyVideographies', function () {
	$controller = new services\VideographyService();
	return App::Json($controller->GetDailyCovers(date('Y-m-d')));
});

App::Get('/services/content/GetVoiceCatalog', function () {
	$controller = new services\VideographyService();
	return App::Json($controller->GetVoiceCatalog());
});

App::Get('/services/content/GetSuggestions', function () {
	$controller = new services\SuggestionService();
	return App::JsonImmutable($controller->GetSuggestions(Params::GetMandatory('p'), Params::GetIntMandatory('id')));
});

App::Get('/services/content/GetViewerQueue', function () {
	$controller = new services\SuggestionService();
	return App::Json($controller->GetViewerQueue(Params::GetMandatory('kind'), Params::GetIntMandatory('id')));
});

App::Get('/services/content/GetReelInfo', function () {
	$controller = new services\ReelService();
	return App::Json($controller->GetInfo(Params::GetMandatory('kind'), Params::GetIntMandatory('id'), Params::Get('topic')));
});

App::Post('/services/content/SetLike', function () {
	if (Context::Settings()->readonlyForMaintenance)
		throw new PublicException('El sitio está en mantenimiento. Intente más tarde.');
	$controller = new services\ReelService();
	return App::Json($controller->SetLike(Params::GetMandatory('kind'), Params::GetIntMandatory('id'), Params::Get('topic'),
		Params::GetMandatory('visitor'), Params::GetBoolMandatory('liked')));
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
	$events = Params::Get('events');
	if ($events !== null)
		$controller->RegisterEvents($events);
	else
		$controller->RegisterVideoUse(Params::GetIntMandatory('videoId'), Params::GetMandatory('event'),
			floatval(Params::Get('fraction', 0)));
	return App::Json(['Status' => 'OK']);
});

App::$app->post('/services/content/SyncSeen', function () {
	if ($app = Session::CheckSessionAlive())
		return $app;
	$controller = new services\UserViewService();
	return App::Json($controller->Sync(Params::GetMandatory('items')));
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
