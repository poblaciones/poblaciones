<?php

use Symfony\Component\HttpFoundation\Request;

use helena\classes\App;
use helena\classes\Session;
use helena\services\annotations as services;
use minga\framework\Params;

// Solapa «Recepción» de la configuración de la cartografía. Aquí w es el id de borrador.

App::$app->get('/services/backoffice/GetWorkReception', function (Request $request) {
	$workId = Params::GetIntMandatory('w');
	if ($denied = Session::CheckIsWorkReader($workId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->GetPolicy($workId));
});

App::$app->post('/services/backoffice/SaveWorkReception', function (Request $request) {
	$workId = Params::GetIntMandatory('w');
	if ($denied = Session::CheckIsWorkAdministrator($workId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->SavePolicy($workId, Params::GetJsonMandatory('d', true)));
});
