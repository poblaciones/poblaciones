<?php

use Symfony\Component\HttpFoundation\Request;

use helena\classes\App;
use helena\classes\Session;
use helena\services\annotations as services;
use helena\services\common\BaseService;
use helena\services\backoffice\publish\PublishDataTables;
use minga\framework\Params;

// Anotaciones de usuarios. Las listas y sus elementos exigen sesión; el envío de comentarios a una cartografía, no.
// Los ids de cartografía que llegan del visor (w) son los publicados; los de borrador se obtienen con Unshardify.

App::$app->get('/services/annotations/GetLists', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	$service = new services\AnnotationListService();
	return App::Json($service->GetLists(Session::GetCurrentUser()->GetUserId()));
});

App::$app->get('/services/annotations/GetList', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	$service = new services\AnnotationListService();
	return App::Json($service->GetList(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId()));
});

App::$app->post('/services/annotations/CreateList', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationListService();
	return App::Json($service->CreateList(Session::GetCurrentUser()->GetUserId(), Params::GetJsonMandatory('d', true)));
});

App::$app->post('/services/annotations/UpdateList', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationListService();
	return App::Json($service->UpdateList(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId(), Params::GetJsonMandatory('d', true)));
});

App::$app->post('/services/annotations/DeleteList', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationListService();
	$service->DeleteList(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId());
	return App::Json(BaseService::OK);
});

App::$app->post('/services/annotations/StopViewingList', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	$service = new services\AnnotationListService();
	$service->StopViewing(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId());
	return App::Json(BaseService::OK);
});

App::$app->get('/services/annotations/GetListItems', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	$service = new services\AnnotationItemService();
	return App::Json($service->GetItems(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId()));
});

App::$app->post('/services/annotations/CreateItem', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->CreateItem(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId(), Params::GetJsonMandatory('d', true)));
});

App::$app->post('/services/annotations/UpdateItem', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->UpdateItem(Params::GetIntMandatory('i'), Session::GetCurrentUser()->GetUserId(), Params::GetJsonMandatory('d', true)));
});

App::$app->post('/services/annotations/DeleteItem', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	$service->DeleteItem(Params::GetIntMandatory('i'), Session::GetCurrentUser()->GetUserId());
	return App::Json(BaseService::OK);
});

// Respuestas de un comentario: bloques que se suman a su contenido (b: id del bloque; t: texto)

App::$app->post('/services/annotations/AddItemBlock', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->AddBlock(Params::GetIntMandatory('i'), Session::GetCurrentUser()->GetUserId(), Params::Get('t')));
});

App::$app->post('/services/annotations/UpdateItemBlock', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->UpdateBlock(Params::GetIntMandatory('b'), Session::GetCurrentUser()->GetUserId(), Params::Get('t')));
});

App::$app->post('/services/annotations/DeleteItemBlock', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->DeleteBlock(Params::GetIntMandatory('b'), Session::GetCurrentUser()->GetUserId()));
});

// Importación y exportación de los elementos de una lista (f: geojson, kml o csv; t: contenido del archivo; p: solo validar)

App::$app->post('/services/annotations/ImportItems', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	Session::CheckReadonlyForMaintenanceService();
	$service = new services\AnnotationItemService();
	return App::Json($service->Import(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId(),
		Params::GetMandatory('f'), Params::GetMandatory('t'), Params::GetBool('p') == false));
});

App::$app->get('/services/annotations/ExportItems', function (Request $request) {
	if ($denied = Session::CheckSessionAlive()) return $denied;
	$service = new services\AnnotationItemService();
	return App::Json($service->Export(Params::GetIntMandatory('l'), Session::GetCurrentUser()->GetUserId(), Params::GetMandatory('f')));
});

// Recepción de comentarios: visitantes

App::$app->get('/services/annotations/GetReceptionInfo', function (Request $request) {
	$workId = Params::GetIntMandatory('w');
	if ($denied = Session::CheckIsWorkPublicOrAccessible($workId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->GetViewerInfo($workId));
});

App::$app->get('/services/annotations/GetCommentCaptcha', function (Request $request) {
	$captcha = new services\CommentCaptcha();
	if ($captcha->IsSolved())
		return App::Json(['Solved' => true, 'Question' => '']);
	return App::Json($captcha->NewChallenge());
});

App::$app->post('/services/annotations/SolveCommentCaptcha', function (Request $request) {
	$captcha = new services\CommentCaptcha();
	$captcha->Solve(Params::GetMandatory('a'));
	return App::Json(['Solved' => true, 'Question' => '']);
});

App::$app->post('/services/annotations/SendComment', function (Request $request) {
	Session::CheckReadonlyForMaintenanceService();
	$workId = Params::GetIntMandatory('w');
	if ($denied = Session::CheckIsWorkPublicOrAccessible($workId)) return $denied;
	$service = new services\ReceptionService();
	$result = $service->SendComment($workId, Params::GetJsonMandatory('d', true), Params::GetJson('c', true),
		Params::GetBool('a'), new services\CommentCaptcha());
	return App::Json($result);
});

// Recepción de comentarios: quienes administran la cartografía

App::$app->get('/services/annotations/GetReceivedItems', function (Request $request) {
	$draftWorkId = PublishDataTables::Unshardify(Params::GetIntMandatory('w'));
	if ($denied = Session::CheckIsWorkAdministrator($draftWorkId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->GetReceived($draftWorkId, Params::Get('s')));
});

App::$app->get('/services/annotations/ExportReceivedItems', function (Request $request) {
	$draftWorkId = PublishDataTables::Unshardify(Params::GetIntMandatory('w'));
	if ($denied = Session::CheckIsWorkAdministrator($draftWorkId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->ExportReceived($draftWorkId, Params::GetMandatory('f')));
});

App::$app->post('/services/annotations/SetReceivedStatus', function (Request $request) {
	$draftWorkId = PublishDataTables::Unshardify(Params::GetIntMandatory('w'));
	if ($denied = Session::CheckIsWorkAdministrator($draftWorkId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->SetStatus($draftWorkId, Params::GetIntMandatory('i'), Params::GetMandatory('s')));
});

App::$app->post('/services/annotations/UpdateReceivedItem', function (Request $request) {
	$draftWorkId = PublishDataTables::Unshardify(Params::GetIntMandatory('w'));
	if ($denied = Session::CheckIsWorkAdministrator($draftWorkId)) return $denied;
	$service = new services\ReceptionService();
	return App::Json($service->UpdateReceived($draftWorkId, Params::GetIntMandatory('i'), Params::GetJsonMandatory('d', true)));
});

App::$app->post('/services/annotations/DeleteReceivedItem', function (Request $request) {
	$draftWorkId = PublishDataTables::Unshardify(Params::GetIntMandatory('w'));
	if ($denied = Session::CheckIsWorkAdministrator($draftWorkId)) return $denied;
	$service = new services\ReceptionService();
	$service->DeleteReceived($draftWorkId, Params::GetIntMandatory('i'));
	return App::Json(BaseService::OK);
});
