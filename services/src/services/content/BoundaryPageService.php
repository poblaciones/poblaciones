<?php

namespace helena\services\content;

use helena\classes\Links;
use helena\db\content\BoundaryPageModel;
use helena\db\frontend\MetadataModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Ficha de una delimitación. */
class BoundaryPageService extends BaseService
{
	public function GetBoundary(int $boundaryId, ?int $versionId) : array
	{
		Profiling::BeginTimer();
		$model = new BoundaryPageModel();
		$boundary = $model->Boundary($boundaryId);
		$versions = $model->Versions($boundaryId);
		if ($boundary === null || count($versions) === 0)
			throw new PublicException('La delimitación no está disponible.');

		$version = $versions[0];
		foreach ($versions as $candidate)
		{
			if (intval($candidate['Id']) === $versionId)
				$version = $candidate;
		}

		$items = [];
		foreach ($model->Items(intval($version['Id'])) as $item)
		{
			$population = null;
			if ($item['Population'] !== null)
				$population = floatval($item['Population']);
			$items[] = ['Id' => intval($item['Id']), 'Caption' => $item['Caption'], 'Code' => $item['Code'],
				'Area' => floatval($item['Area']) / 1000000, 'Population' => $population, 'HasPage' => intval($item['HasPage']) === 1];
		}

		$files = [];
		if ($version['MetadataId'] !== null)
			$files = (new MetadataModel())->GetMetadataFiles($version['MetadataId']);

		$versionList = [];
		foreach ($versions as $candidate)
			$versionList[] = ['Id' => intval($candidate['Id']), 'Caption' => $candidate['Caption']];

		$ret = ['Id' => $boundaryId, 'Caption' => $boundary['Caption'], 'GroupCaption' => $boundary['GroupCaption'],
			'Versions' => $versionList, 'VersionId' => intval($version['Id']), 'Abstract' => ContentHtml::FromMetadata($version['Abstract']),
			'Authors' => AuthorNames::Links($version['Authors']), 'Citation' => SourceCitation::Build($version['Authors'], $version['PublicationDate'],
				(string) $version['MetadataCaption']),
			'MetadataId' => $version['MetadataId'], 'Files' => $files, 'Items' => $items,
			'Outline' => OutlinePath::Build($model->Shapes(intval($version['Id']))),
			'Url' => Links::GetBoundaryStableUrl($boundaryId),
			'MapUrl' => Links::GetBoundaryUrl($boundaryId)];
		Profiling::EndTimer();
		return $ret;
	}
}
