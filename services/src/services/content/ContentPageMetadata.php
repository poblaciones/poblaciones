<?php

namespace helena\services\content;

use helena\classes\App;
use helena\db\content\VideoModel;
use minga\framework\Profiling;

/** Título, descripción e imagen de cada dirección, para buscadores y para compartir. */
class ContentPageMetadata
{
	private const SITE_DESCRIPTION = 'Plataforma abierta de datos espaciales';

	/** Devuelve null si la dirección es válida pero el contenido no existe. */
	public function Describe(string $page, string $relativePath) : ?array
	{
		$segments = explode('/', $relativePath);
		if ($page === 'home')
			return $this->Metadata(null, self::SITE_DESCRIPTION, null, true);
		if ($page === 'contact')
			return $this->Metadata('Contacto', self::SITE_DESCRIPTION, null, true);
		if ($page === 'subscribe')
			return $this->Metadata('Suscribirse', self::SITE_DESCRIPTION, null, true);
		if ($page === 'preview')
			return $this->Metadata('Vista previa', self::SITE_DESCRIPTION, null, false);
		if ($page === 'video')
			return $this->DescribeVideo($segments[1]);
		if ($page === 'work')
			return $this->DescribeWork(intval($segments[1]));
		if ($page === 'boundary')
			return $this->DescribeBoundary(intval($segments[1]));
		if ($page === 'place' || $page === 'placeList')
			return $this->DescribePlace($page, $segments);
		if ($page === 'author')
			return $this->DescribePerson((new AuthorService())->FindAuthor($segments[1]));
		if ($page === 'institution')
			return $this->DescribePerson((new AuthorService())->FindInstitution($segments[1]));
		if ($page === 'catalog')
			return $this->Metadata('Catálogo', 'Indicadores y delimitaciones disponibles', null, true);
		if ($page === 'timeline')
			return $this->Metadata('Línea de tiempo', 'Qué datos hay para cada año', null, true);
		if ($page === 'search')
			return $this->Metadata('Resultados', self::SITE_DESCRIPTION, null, false);
		if ($page === 'news')
		{
			if (count($segments) === 1)
				return $this->Metadata('Novedades', self::SITE_DESCRIPTION, null, true);
			return $this->DescribePage(PageService::TYPE_NEWS, $segments[1]);
		}
		if ($page === 'textPage' || $page === 'institutional')
			return $this->DescribePage(PageService::TYPE_TEXT, $segments[0]);
		if ($page === 'topic')
			return $this->DescribeTopic($segments[1]);
		return $this->Metadata('Videos', self::SITE_DESCRIPTION, null, false);
	}

	private function DescribeVideo(string $slug) : ?array
	{
		$video = (new VideoModel())->FindPublished($slug);
		if ($video === null)
			return null;
		$video = VideoLinkMarks::ApplyTo($video);
		$image = $this->MediaAddress($video['Cover'], $video['CoverVersion']);
		$ret = $this->Metadata($video['Caption'], (string) $video['Summary'], $image, true);
		$ret['StructuredData'] = [
			'@context' => 'https://schema.org',
			'@type' => 'VideoObject',
			'name' => $video['Caption'],
			'description' => $ret['Description'],
			'thumbnailUrl' => $image,
			'contentUrl' => $this->MediaAddress($video['File'], $video['FileVersion']),
			'uploadDate' => $video['Date'],
			'duration' => 'PT' . intval($video['DurationSeconds']) . 'S',
		];
		return $ret;
	}

	private function DescribeWork(int $workId) : ?array
	{
		Profiling::BeginTimer();
		$work = App::Db()->fetchAssoc("SELECT met_title, met_abstract, wrk_is_private, wrk_is_indexed
			FROM work JOIN metadata ON met_id = wrk_metadata_id WHERE wrk_id = ?", [$workId]);
		if ($work === null)
		{
			Profiling::EndTimer();
			return null;
		}
		// De las privadas no se adelanta nada: su contenido se muestra a quien tenga acceso.
		if (intval($work['wrk_is_private']) === 1)
		{
			$result = $this->Metadata('Cartografía', self::SITE_DESCRIPTION, null, false);
			Profiling::EndTimer();
			return $result;
		}
		$abstract = trim(html_entity_decode(strip_tags((string) $work['met_abstract']), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
		$ret = $this->Metadata($work['met_title'], $abstract, null, intval($work['wrk_is_indexed']) === 1);
		$ret['StructuredData'] = [
			'@context' => 'https://schema.org',
			'@type' => 'Dataset',
			'name' => $work['met_title'],
			'description' => $ret['Description'],
			'url' => App::AbsoluteUrl(App::Settings()->Content()->BasePath . '/cartografia/' . $workId),
			'isAccessibleForFree' => true,
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function DescribeBoundary(int $boundaryId) : ?array
	{
		Profiling::BeginTimer();
		$boundary = App::Db()->fetchAssoc("SELECT bou_caption, bou_is_private FROM boundary WHERE bou_id = ?", [$boundaryId]);
		if ($boundary === null)
		{
			Profiling::EndTimer();
			return null;
		}
		if (intval($boundary['bou_is_private']) === 1)
		{
			$result = $this->Metadata('Delimitación', self::SITE_DESCRIPTION, null, false);
			Profiling::EndTimer();
			return $result;
		}
		$result = $this->Metadata($boundary['bou_caption'], 'Delimitación: ' . $boundary['bou_caption'], null, true);
		Profiling::EndTimer();
		return $result;
	}

	private function DescribePlace(string $page, array $segments) : ?array
	{
		Profiling::BeginTimer();
		// «lugar/{id}» o «lugares/{nivel}/{id}».
		$itemId = intval($segments[1]);
		if ($page === 'placeList')
			$itemId = intval($segments[2]);
		$caption = App::Db()->fetchScalarNullable("SELECT cpc_caption FROM content_place
			WHERE cpc_clipping_region_item_id = ? AND cpc_has_page = 1", [$itemId]);
		if ($caption === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = $this->Metadata($caption, 'Población, hogares y condiciones de vida: ' . $caption, null, true);
		Profiling::EndTimer();
		return $result;
	}

	private function DescribePerson(?array $person) : ?array
	{
		if ($person === null)
			return null;
		return $this->Metadata($person['Caption'], 'Cartografías y videos de ' . $person['Caption'], null, $person['IsIndexed']);
	}

	private function DescribePage(string $type, string $slug) : ?array
	{
		$page = (new PageService())->FindPublished($type, $slug);
		if ($page === null)
			return null;
		$image = null;
		if ($page['Image'] !== null)
			$image = $this->MediaAddress($page['Image']);
		$summary = (string) $page['Summary'];
		if ($summary === '')
			$summary = mb_substr(trim(strip_tags((string) $page['Body'])), 0, 200);
		$ret = $this->Metadata($page['Caption'], $summary, $image, true);
		$ret['NoScript'] = (string) $page['Body'];
		return $ret;
	}

	private function DescribeTopic(string $slug) : ?array
	{
		Profiling::BeginTimer();
		$caption = App::Db()->fetchScalarNullable("SELECT lgr_caption FROM metric_group WHERE lgr_slug = ?", [$slug]);
		if ($caption === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = $this->Metadata($caption, self::SITE_DESCRIPTION, null, true);
		Profiling::EndTimer();
		return $result;
	}

	private function Metadata(?string $title, string $description, ?string $image, bool $index) : array
	{
		if ($description === '')
			$description = self::SITE_DESCRIPTION;
		return ['Title' => $title, 'Description' => $description, 'Image' => $image, 'Index' => $index,
			'NoScript' => '', 'StructuredData' => null];
	}

	private function MediaAddress(?string $relativePath, ?string $version = null) : ?string
	{
		if ($relativePath === null)
			return null;
		$address = App::Settings()->Content()->MediaUrl . '/' . $relativePath;
		if ($version !== null)
			$address .= '?v=' . $version;
		if (preg_match('#^https?://#i', $address) === 1)
			return $address;
		return App::AbsoluteUrl($address);
	}
}
