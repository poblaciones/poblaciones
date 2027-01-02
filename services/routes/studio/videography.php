<?php

use helena\classes\App;
use helena\classes\AutomationAuth;
use helena\services\content\videographies\VoiceLibrary;
use helena\services\studio as services;
use minga\framework\Params;
use minga\framework\PublicException;

function VideographyStudioRoute(string $name, callable $action)
{
	App::GetOrPost('/services/studio/' . $name, function () use ($action) {
		if ($app = CheckStudioAccess())
			return $app;
		return App::Json($action(new services\StudioVideographyService()));
	});
}

VideographyStudioRoute('GetVideographyOverview', fn($service) => $service->GetOverview());
VideographyStudioRoute('ImportVideographyDefinitions', fn($service) => $service->ImportDefinitions());
VideographyStudioRoute('ImportVideographyProposals', fn($service) => $service->ImportProposals());
VideographyStudioRoute('GetVideographyTexts', fn($service) => $service->GetTexts());
VideographyStudioRoute('UpdateVideographyText',
	fn($service) => $service->UpdateText(Params::GetIntMandatory('id'), Params::GetMandatory('text')));
VideographyStudioRoute('ProposeVideographyText',
	fn($service) => $service->ProposeText(Params::GetIntMandatory('id'), Params::GetMandatory('text')));
VideographyStudioRoute('SetVideographyTextStatus', fn($service) => $service->SetTextStatus(
	json_decode(Params::GetMandatory('ids'), true, 512, JSON_THROW_ON_ERROR), Params::GetMandatory('status')));
VideographyStudioRoute('GetVideographyIndicators', fn($service) => $service->GetIndicators());
VideographyStudioRoute('UpdateVideographyIndicator', fn($service) => $service->UpdateIndicator(Params::GetIntMandatory('id'),
	json_decode(Params::GetMandatory('fields'), true, 512, JSON_THROW_ON_ERROR)));
VideographyStudioRoute('GetVideographyLevels', fn($service) => $service->GetLevels());
VideographyStudioRoute('UpdateVideographyLevel', fn($service) => $service->UpdateLevel(Params::GetIntMandatory('id'),
	json_decode(Params::GetMandatory('fields'), true, 512, JSON_THROW_ON_ERROR)));
VideographyStudioRoute('GetVideographyTemplates', fn($service) => $service->GetTemplates());
VideographyStudioRoute('SetVideographyTemplateEnabled',
	fn($service) => $service->SetTemplateEnabled(Params::GetIntMandatory('id'), Params::GetBoolMandatory('enabled')));
VideographyStudioRoute('SetVideographyStyleEnabled',
	fn($service) => $service->SetStyleEnabled(Params::GetIntMandatory('id'), Params::GetBoolMandatory('enabled')));
VideographyStudioRoute('SearchVideographyPlaces', fn($service) => $service->SearchPlaces(Params::GetMandatory('q')));
VideographyStudioRoute('PreviewVideography', fn($service) => $service->Preview(Params::GetIntMandatory('placeId'),
	Params::GetMandatory('topic'), Params::Get('template')));
VideographyStudioRoute('GetVideographyDiagnosis',
	fn($service) => $service->Diagnose(Params::GetIntMandatory('placeId'), Params::GetMandatory('topic')));
VideographyStudioRoute('RedoVideography',
	fn($service) => $service->Redo(Params::GetIntMandatory('placeId'), Params::GetMandatory('topic')));
VideographyStudioRoute('RecalculateVideographies', function ($service) {
	$report = null;
	if (Params::Get('report') !== null)
		$report = json_decode(Params::Get('report'), true, 512, JSON_THROW_ON_ERROR);
	return $service->RecalculateStep($report, Params::GetBoolMandatory('apply'));
});

function VideographyCoverStudioRoute(string $name, callable $action)
{
	App::GetOrPost('/services/studio/' . $name, function () use ($action) {
		if ($app = CheckStudioAccess())
			return $app;
		return App::Json($action(new services\StudioVideographyCoverService()));
	});
}

VideographyCoverStudioRoute('GetPendingVideographyCovers', fn($service) => $service->GetPending(Params::GetInt('after', 0)));
VideographyCoverStudioRoute('GetStoredVideographyCovers', fn($service) => $service->GetStored(Params::GetInt('after', 0)));
VideographyCoverStudioRoute('ClearVideographyCovers', fn($service) => $service->Clear());

App::$app->post('/services/studio/StoreVideographyCover', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$image = base64_decode(Params::GetMandatory('image'), true);
	if ($image === false)
		throw new PublicException('La carátula no se recibió completa.');
	$service = new services\StudioVideographyCoverService();
	return App::Json($service->Store(Params::GetIntMandatory('id'), Params::GetMandatory('hash'), $image));
});

// La usan el studio y una tarea programada, esta última con la clave de API de un administrador.
App::$app->post('/services/studio/CompleteVideographies', function () {
	if (isset($_SERVER['HTTP_X_API_KEY']))
		AutomationAuth::Authenticate();
	if ($app = CheckStudioAccess())
		return $app;
	$service = new services\StudioVideographyService();
	return App::Json($service->CompleteStep(Params::GetInt('after', 0)));
});

// La usa la tarea que graba la voz, con la clave de API de un administrador.
App::$app->post('/services/studio/UploadVoicePiece', function () {
	if (isset($_SERVER['HTTP_X_API_KEY']))
		AutomationAuth::Authenticate();
	if ($app = CheckStudioAccess())
		return $app;
	if (!isset($_FILES['file']) || $_FILES['file']['error'] !== UPLOAD_ERR_OK)
		throw new PublicException('No se recibió el archivo.');
	(new VoiceLibrary())->Store($_FILES['file']['tmp_name'], Params::GetMandatory('name'));
	return App::Json(['Status' => 'OK']);
});
