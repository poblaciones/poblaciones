<?php

use helena\classes\App;
use helena\services\studio as services;
use minga\framework\Params;

App::Get('/services/studio/GetSlides', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->GetSlides(Params::GetMandatory('status')));
});

App::GetOrPost('/services/studio/ApproveSlides', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->Approve(json_decode(Params::GetMandatory('ids'), true)));
});

App::GetOrPost('/services/studio/RejectSlide', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->Reject(Params::GetIntMandatory('id'), Params::GetMandatory('reason')));
});

App::GetOrPost('/services/studio/UpdateSlideText', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->UpdateText(Params::GetIntMandatory('id'), (string) Params::Get('template')));
});

App::GetOrPost('/services/studio/CreateManualSlide', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->CreateManual(Params::GetIntMandatory('workId'), Params::GetMandatory('text'),
		(string) Params::Get('detail')));
});

App::Get('/services/studio/GetVariableText', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->GetVariableText(Params::GetIntMandatory('variableId')));
});

App::GetOrPost('/services/studio/SaveVariableText', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->SaveVariableText(Params::GetIntMandatory('variableId'),
		json_decode(Params::GetMandatory('text'), true)));
});

App::Get('/services/studio/GetSlideTargets', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->GetProposalTargets());
});

App::GetOrPost('/services/studio/ProposeSlides', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->Propose(Params::GetInt('workId'), Params::GetInt('boundaryId')));
});

App::Get('/services/studio/GetSlideCalendar', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->GetCalendar());
});

App::GetOrPost('/services/studio/FixSlide', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->FixEntry(Params::GetMandatory('date'), Params::GetIntMandatory('order'),
		Params::GetIntMandatory('slideId')));
});

App::GetOrPost('/services/studio/ClearSlideDay', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioSlideService();
	return App::Json($controller->ClearDay(Params::GetMandatory('date')));
});
