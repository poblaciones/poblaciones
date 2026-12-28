<?php

use helena\classes\App;
use helena\services\studio as services;
use minga\framework\Params;

App::Get('/services/studio/GetSummary', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioHomeService();
	return App::Json($controller->GetSummary());
});

App::Get('/services/studio/GetStatistics', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioStatisticsService();
	return App::Json($controller->GetStatistics(Params::Get('month')));
});

App::Get('/services/studio/GetHistory', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\ContentHistory();
	return App::Json($controller->GetEntries(Params::GetMandatory('table'), Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/RestoreHistory', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\ContentHistory();
	$controller->Restore(Params::GetIntMandatory('entryId'));
	return App::Json(['Status' => 'OK']);
});
