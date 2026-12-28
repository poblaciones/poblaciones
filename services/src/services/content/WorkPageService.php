<?php

namespace helena\services\content;

use helena\classes\Links;
use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\db\frontend\MetadataModel;
use helena\db\frontend\WorkModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Ficha de una cartografía. Los datos de cada indicador se piden aparte (WorkTableService). */
class WorkPageService extends BaseService
{
	public function GetWork(int $workId) : array
	{
		Profiling::BeginTimer();
		$workModel = new WorkModel();
		$work = $workModel->GetWork($workId);
		if (!$work)
			throw new PublicException('La cartografía no está disponible.');

		$metadataModel = new MetadataModel();
		$metadata = $metadataModel->GetMetadata($work['met_id']);
		$institutions = [];
		foreach ($metadataModel->GetInstitutions($work['met_id']) as $institution)
			$institutions[] = ['Caption' => $institution['ins_caption'], 'Slug' => Slug::FromCaption($institution['ins_caption'])];

		$metrics = [];
		foreach ($workModel->GetWorkMetricsInfo($workId) as $metric)
			$metrics[] = ['Id' => intval($metric['Id']), 'Name' => $metric['Name']];

		// Como en el resto del sitio: la dirección corta configurada o, si no la hay, la del visor.
		$url = Links::GetWorkStableUrl(Links::GetWorkUrl($workId), $workId);
		$ret = [
			'Id' => $workId,
			'Caption' => $work['met_title'],
			'Authors' => AuthorNames::Links($work['met_authors']),
			'AuthorsText' => $work['met_authors'],
			'Institutions' => $institutions,
			'Abstract' => ContentHtml::FromMetadata($work['met_abstract']),
			'LongAbstract' => ContentHtml::FromMetadata($metadata['met_abstract_long']),
			'Methods' => ContentHtml::FromMetadata($metadata['met_methods']),
			'References' => ContentHtml::FromMetadata($metadata['met_references']),
			'Period' => $metadata['met_period_caption'],
			'Coverage' => $work['met_coverage_caption'],
			'License' => $work['met_license'],
			'PublicationDate' => $work['met_publication_date'],
			'Files' => $metadataModel->GetMetadataFiles($work['met_id']),
			'MetadataId' => intval($work['met_id']),
			'Url' => $url,
			'MapUrl' => Links::GetWorkUrl($workId),
			'HasImage' => $work['wrk_image_id'] !== null,
			'Image' => (new PublicWorkModel())->ImagePath($workId),
			'Video' => self::MainVideo($workId),
			'Metrics' => $metrics,
		];
		Profiling::EndTimer();
		return $ret;
	}

	/** El que se muestra junto al título de la cartografía. */
	public static function MainVideo(int $workId) : ?array
	{
		$videoModel = new VideoModel();
		$main = null;
		foreach ((new PublicWorkModel())->VideosOfWorks([$workId]) as $videoId)
		{
			$video = $videoModel->Find(intval($videoId));
			// Se prefiere un video horizontal; entre iguales, el más reciente.
			if ($video !== null && $video['Status'] === 'P' && ($main === null
				|| [-intval($video['IsVertical']), $video['Date']] > [-intval($main['IsVertical']), $main['Date']]))
				$main = $video;
		}
		return $main;
	}
}
