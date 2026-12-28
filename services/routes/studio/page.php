<?php

use helena\classes\App;
use helena\entities\content as entities;
use helena\services\studio as services;
use minga\framework\Params;

App::Get('/services/studio/GetPages', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPageService();
	return App::Json($controller->GetPages(Params::GetMandatory('type')));
});

App::Get('/services/studio/GetPage', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPageService();
	return App::Json($controller->GetPage(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/UpdatePage', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$page = App::ReconnectJsonParamMandatory(entities\ContentPage::class, 'page');
	$imageDataUrl = Params::Get('image');
	if ($imageDataUrl === '')
		$imageDataUrl = null;
	$controller = new services\StudioPageService();
	return App::Json($controller->UpdatePage($page, $imageDataUrl, Params::Get('removeImage') === 'true'));
});

App::GetOrPost('/services/studio/UploadPageImage', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPageService();
	return App::Json($controller->UploadBodyImage(Params::GetMandatory('image'), Params::GetMandatory('name')));
});

App::GetOrPost('/services/studio/DeletePage', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPageService();
	return App::Json($controller->DeletePage(Params::GetIntMandatory('id')));
});
