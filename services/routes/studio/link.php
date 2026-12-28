<?php

use helena\classes\App;
use helena\entities\content as entities;
use helena\services\studio as services;
use minga\framework\Params;

App::Get('/services/studio/GetLinks', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioLinkService();
	return App::OrmJson($controller->GetLinks());
});

App::GetOrPost('/services/studio/UpdateLink', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$link = App::ReconnectJsonParamMandatory(entities\ContentLink::class, 'link');
	$controller = new services\StudioLinkService();
	return App::Json($controller->UpdateLink($link));
});

App::GetOrPost('/services/studio/DeleteLink', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioLinkService();
	return App::Json($controller->DeleteLink(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/SetLinksOrder', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$linkIds = json_decode(Params::GetMandatory('ids'), true);
	$controller = new services\StudioLinkService();
	return App::Json($controller->SetLinksOrder($linkIds));
});

App::Get('/services/studio/GetRedirects', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioLinkService();
	return App::OrmJson($controller->GetRedirects());
});

App::GetOrPost('/services/studio/UpdateRedirect', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$redirect = App::ReconnectJsonParamMandatory(entities\ContentRedirect::class, 'redirect');
	$controller = new services\StudioLinkService();
	return App::Json($controller->UpdateRedirect($redirect));
});

App::GetOrPost('/services/studio/DeleteRedirect', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioLinkService();
	return App::Json($controller->DeleteRedirect(Params::GetIntMandatory('id')));
});
