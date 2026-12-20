<?php

use Symfony\Component\HttpFoundation\Request;

use helena\classes\App;
use helena\classes\Session;

use helena\services\backoffice as services;
use minga\framework\Params;

// ********************************* Servicios *********************************

App::Get('/services/backoffice/StartSummarize', function (Request $request) {
	$controller = new services\SummarizeService();
	$datasetId = Params::GetIntMandatory('k');
	if ($denied = Session::CheckIsDatasetEditor($datasetId)) return $denied;

	$sumColumnIds = Params::Get('c', '');
	$includeQuantity = Params::GetBool('q');
	$geographyId = Params::GetIntMandatory('a');
	return App::Json($controller->StartSummarize($datasetId, $sumColumnIds, $geographyId, $includeQuantity));
});

App::Get('/services/backoffice/StepSummarize', function (Request $request) {
	$controller = new services\SummarizeService();
	$key = Params::GetMandatory('k');
	return App::Json($controller->StepSummarize($key));
});

App::Get('/services/backoffice/AddSummarizeIndicators', function (Request $request) {
	$controller = new services\SummarizeService();
	$datasetId = Params::GetIntMandatory('k');
	if ($denied = Session::CheckIsDatasetEditor($datasetId)) return $denied;

	$quantityColumnId = Params::GetInt('q');
	$addDefaultCount = Params::GetBoolMandatory('d');
	$quantityCaption = Params::Get('n');
	$sourceDatasetId = Params::GetIntMandatory('s');
	if ($denied = Session::CheckIsDatasetReader($sourceDatasetId)) return $denied;
	return App::Json($controller->AddSummarizeIndicators($datasetId, $quantityColumnId, $addDefaultCount, $quantityCaption, $sourceDatasetId));
});
