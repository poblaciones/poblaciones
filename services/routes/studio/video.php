<?php

use helena\classes\App;
use helena\entities\content as entities;
use helena\services\studio as services;
use minga\framework\Params;

App::Get('/services/studio/GetVideos', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->GetVideos());
});

App::Get('/services/studio/GetVideo', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->GetVideo(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/UpdateVideo', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$data = json_decode(Params::GetMandatory('video'), true);
	$controller = new services\StudioVideoService();
	return App::Json($controller->UpdateVideo($data));
});

App::GetOrPost('/services/studio/PublishVideos', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$videoIds = json_decode(Params::GetMandatory('ids'), true);
	$controller = new services\StudioVideoService();
	return App::Json($controller->PublishVideos($videoIds));
});

App::GetOrPost('/services/studio/DeleteVideo', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->DeleteVideo(Params::GetIntMandatory('id')));
});

App::GetOrPost('/services/studio/StartUpload', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->StartUpload());
});

App::Post('/services/studio/UploadChunk', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->UploadChunk(Params::GetMandatory('b'), Params::GetIntMandatory('offset')));
});

App::GetOrPost('/services/studio/CompleteUpload', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$bucketId = Params::Get('bucketId');
	if ($bucketId === '')
		$bucketId = null;
	$cover = Params::Get('cover');
	if ($cover === '')
		$cover = null;
	$metadata = json_decode(Params::Get('metadata', '{}'), true);
	$controller = new services\StudioVideoService();
	return App::Json($controller->CompleteUpload(Params::GetIntMandatory('videoId'), $bucketId, $cover, $metadata));
});

App::Get('/services/studio/GetLinkableSources', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoImportService();
	return App::Json($controller->GetLinkableSources(json_decode(Params::GetMandatory('workIds'), true),
		json_decode(Params::GetMandatory('boundaryIds'), true)));
});

App::Post('/services/studio/ImportVideo', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$data = json_decode(Params::GetMandatory('video'), true);
	$bucketId = null;
	$metadata = null;
	if (Params::Get('bucketId', '') !== '')
	{
		$bucketId = Params::Get('bucketId');
		$metadata = json_decode(Params::GetMandatory('metadata'), true);
	}
	$cover = null;
	if (Params::Get('cover', '') !== '')
		$cover = Params::Get('cover');
	$controller = new services\StudioVideoImportService();
	return App::Json($controller->ImportVideo($data, $bucketId, $cover, $metadata, Params::GetBool('publish')));
});

App::Get('/services/studio/GetStorageUsage', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->GetStorageUsage());
});

App::Get('/services/studio/GetTopics', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->GetTopics());
});

App::Get('/services/studio/SearchSources', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->SearchSources(Params::GetMandatory('text')));
});

App::Get('/services/studio/GetVideoTypes', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::OrmJson($controller->GetVideoTypes());
});

App::GetOrPost('/services/studio/UpdateVideoType', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$type = App::ReconnectJsonParamMandatory(entities\ContentVideoType::class, 'type');
	$controller = new services\StudioVideoService();
	return App::Json($controller->UpdateVideoType($type));
});

App::GetOrPost('/services/studio/DeleteVideoType', function () {
	if ($app = CheckStudioAccess())
		return $app;
	$controller = new services\StudioVideoService();
	return App::Json($controller->DeleteVideoType(Params::GetIntMandatory('id')));
});
