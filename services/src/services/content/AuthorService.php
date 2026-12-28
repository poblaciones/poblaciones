<?php

namespace helena\services\content;

use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Página de un autor o de una institución: sus cartografías, videos, indicadores y con quiénes publica. */
class AuthorService extends BaseService
{
	public const TYPE_AUTHOR = 'author';
	public const TYPE_INSTITUTION = 'institution';

	public function GetAuthor(string $slug) : array
	{
		Profiling::BeginTimer();
		$author = $this->FindAuthor($slug);
		if ($author === null)
			throw new PublicException('No hay contenidos de esa persona.');
		$ret = $this->BuildPage($author['Caption'], $author['WorkIds'], self::TYPE_AUTHOR, $slug);
		Profiling::EndTimer();
		return $ret;
	}

	public function GetInstitution(string $slug) : array
	{
		Profiling::BeginTimer();
		$institution = $this->FindInstitution($slug);
		if ($institution === null)
			throw new PublicException('No hay contenidos de esa institución.');
		$ret = $this->BuildPage($institution['Caption'], $institution['WorkIds'], self::TYPE_INSTITUTION, $slug);
		Profiling::EndTimer();
		return $ret;
	}

	/** @return array|null Caption, WorkIds e IsIndexed (si alguna de sus cartografías está en los listados) */
	public function FindAuthor(string $slug) : ?array
	{
		$workIds = [];
		$caption = null;
		$isIndexed = false;
		foreach ((new PublicWorkModel())->PublicAuthorships() as $work)
		{
			foreach (AuthorNames::Split($work['Authors']) as $name)
			{
				if (Slug::FromCaption($name) === $slug)
				{
					$workIds[$work['Id']] = true;
					$caption = $name;
					if (intval($work['IsIndexed']) === 1)
						$isIndexed = true;
				}
			}
		}
		if ($caption === null)
			return null;
		return ['Caption' => $caption, 'WorkIds' => array_keys($workIds), 'IsIndexed' => $isIndexed];
	}

	public function FindInstitution(string $slug) : ?array
	{
		$model = new PublicWorkModel();
		$ids = [];
		$caption = null;
		foreach ($model->PublicInstitutions() as $institution)
		{
			if (Slug::FromCaption($institution['Caption']) === $slug)
			{
				$ids[] = $institution['Id'];
				$caption = $institution['Caption'];
			}
		}
		if ($caption === null)
			return null;
		return ['Caption' => $caption, 'WorkIds' => $model->WorksOfInstitutions($ids), 'IsIndexed' => true];
	}

	private function BuildPage(string $caption, array $workIds, string $type, string $slug) : array
	{
		$model = new PublicWorkModel();
		$works = $model->ByIds($workIds);
		$authors = [];
		foreach ($works as $work)
		{
			foreach (AuthorNames::Links($work['Authors']) as $author)
			{
				if ($type !== self::TYPE_AUTHOR || $author['Slug'] !== $slug)
					$authors[$author['Slug']] = $author;
			}
		}
		$institutions = [];
		foreach ($model->InstitutionsOfWorks($workIds) as $institution)
		{
			$institutionSlug = Slug::FromCaption($institution['Caption']);
			if ($type !== self::TYPE_INSTITUTION || $institutionSlug !== $slug)
				$institutions[$institutionSlug] = ['Caption' => $institution['Caption'], 'Slug' => $institutionSlug];
		}
		$videoModel = new VideoModel();
		$videos = [];
		foreach ($model->VideosOfWorks($workIds) as $videoId)
		{
			$video = $videoModel->Find(intval($videoId));
			// El reel con video largo se ofrece desde la página del largo.
			if ($video !== null && $video['Status'] === 'P' && !(intval($video['IsVertical']) === 1 && $video['LongSlug'] !== null))
				$videos[] = $video;
		}
		ksort($authors);
		ksort($institutions);
		return ['Caption' => $caption, 'Works' => WorkCards::Build($works), 'Videos' => $videos,
			'Metrics' => $model->MetricsOfWorks($workIds), 'Authors' => array_values($authors),
			'Institutions' => array_values($institutions)];
	}
}
