<?php

use helena\classes\App;
use helena\services\content\calculation\CalculationStatus;
use helena\services\content\calculation\PlaceCalculation;
use helena\services\studio as services;
use minga\framework\Params;
use minga\framework\PublicException;

App::Get('/services/studio/GetPlaceLevels', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->GetPlaceLevels());
});

App::Get('/services/studio/SearchRegionItems', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->SearchRegionItems(Params::GetMandatory('q')));
});

App::GetOrPost('/services/studio/UpdatePlaceLevel', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->UpdatePlaceLevel(json_decode(Params::GetMandatory('level'), true)));
});

App::GetOrPost('/services/studio/UpdatePlaceException', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->UpdateException(json_decode(Params::GetMandatory('exception'), true)));
});

App::GetOrPost('/services/studio/DeletePlaceException', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->DeleteException(Params::GetIntMandatory('id')));
});

App::Get('/services/studio/GetEditions', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->GetEditions());
});

App::GetOrPost('/services/studio/UpdateEdition', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->UpdateEdition(json_decode(Params::GetMandatory('edition'), true)));
});

App::GetOrPost('/services/studio/DeleteEdition', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceLevelService();
	return App::Json($controller->DeleteEdition(Params::GetIntMandatory('id')));
});

App::Get('/services/studio/GetMeasures', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->GetMeasures());
});

App::Get('/services/studio/SearchMetrics', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->SearchMetrics(Params::GetMandatory('q')));
});

App::GetOrPost('/services/studio/UpdateMeasure', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->UpdateMeasure(json_decode(Params::GetMandatory('measure'), true)));
});

App::GetOrPost('/services/studio/DeleteMeasure', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->DeleteMeasure(Params::GetIntMandatory('id')));
});

App::Get('/services/studio/GetMeasureSources', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->GetMeasureSources(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/UpdateMeasureSources', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->UpdateSources(Params::GetIntMandatory('categoryId'), Params::GetIntMandatory('versionId'),
		json_decode(Params::GetMandatory('terms'), true)));
});

App::GetOrPost('/services/studio/ConfirmMeasureProposals', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->ConfirmProposals(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/SetMeasureExclusion', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioMeasureService();
	return App::Json($controller->SetExclusion(Params::GetIntMandatory('measureId'), Params::GetIntMandatory('versionId'),
		Params::GetIntMandatory('excluded') === 1, Params::Get('reason')));
});

App::Get('/services/studio/SearchPlacesToCheck', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceCheckService();
	return App::Json($controller->SearchPlaces(Params::GetMandatory('q')));
});

App::Get('/services/studio/CheckPlace', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioPlaceCheckService();
	return App::Json($controller->CheckPlace(Params::GetIntMandatory('id')));
});

App::Get('/services/studio/GetPlaceCalculationStatus', function () {
	if ($app = CheckStudioAccess())
		return $app;
	return App::Json((new CalculationStatus())->Get());
});

App::GetOrPost('/services/studio/StartPlaceCalculation', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$mode = Params::GetMandatory('m');
	if (!in_array($mode, [PlaceCalculation::MODE_ALL, PlaceCalculation::MODE_MEASURE, PlaceCalculation::MODE_PENDING], true))
		throw new PublicException('El tipo de cálculo no es válido.');
	$controller = new PlaceCalculation();
	return App::Json($controller->Start($mode, Params::GetInt('measure')));
});

App::GetOrPost('/services/studio/StepPlaceCalculation', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new PlaceCalculation();
	return App::Json($controller->Step(Params::GetMandatory('k')));
});
