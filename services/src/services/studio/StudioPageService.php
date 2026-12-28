<?php

namespace helena\services\studio;

use helena\classes\Account;
use helena\classes\App;
use helena\entities\content as entities;
use helena\services\common\BaseService;
use helena\services\content\ContentHtml;
use helena\services\content\ContentRoutes;
use helena\services\content\MediaStorage;
use helena\services\content\PlainText;
use helena\services\content\Slug;
use minga\framework\Profiling;
use minga\framework\PublicException;

class StudioPageService extends BaseService
{
	public const TYPE_NEWS = 'N';
	public const TYPE_TEXT = 'T';
	private const IMAGE_MAX_WIDTH = 1200;

	public function GetPages(string $type) : array
	{
		Profiling::BeginTimer();
		$ret = App::Db()->fetchAll("SELECT cpa_id AS Id, cpa_type AS Type, cpa_caption AS Caption, cpa_slug AS Slug,
				cpa_date AS Date, cpa_status AS Status, cpa_image AS Image, cpa_work_id AS WorkId, cpa_boundary_id AS BoundaryId
			FROM content_page WHERE cpa_type = ? ORDER BY cpa_date DESC, cpa_id DESC", [$type]);
		Profiling::EndTimer();
		return $ret;
	}

	/** Los campos llevan el nombre de las propiedades de la entidad: studio los devuelve al guardar. */
	public function GetPage(int $pageId) : array
	{
		Profiling::BeginTimer();
		$page = App::Db()->fetchAssoc("SELECT cpa_id AS Id, cpa_type AS Type, cpa_caption AS Caption, cpa_slug AS Slug,
				cpa_summary AS Summary, cpa_body AS Body, cpa_image AS Image, cpa_image_description AS ImageDescription,
				cpa_status AS Status, cpa_date AS Date, cpa_work_id AS WorkId, cpa_boundary_id AS BoundaryId,
				IFNULL(met_title, bou_caption) AS SourceCaption
			FROM content_page
			LEFT JOIN work ON wrk_id = cpa_work_id
			LEFT JOIN metadata ON met_id = wrk_metadata_id
			LEFT JOIN boundary ON bou_id = cpa_boundary_id
			WHERE cpa_id = ?", [$pageId]);
		if ($page === null)
			throw new PublicException('La página ya no existe.');
		$page['Id'] = intval($page['Id']);
		$page['MediaUrl'] = App::Settings()->Content()->MediaUrl;
		Profiling::EndTimer();
		return $page;
	}

	/**
	 * @param string|null $imageDataUrl imagen nueva, o null para conservar la que tiene.
	 */
	public function UpdatePage(entities\ContentPage $page, ?string $imageDataUrl, bool $removeImage) : array
	{
		Profiling::BeginTimer();
		$isNew = !$page->getId();
		$previous = null;
		if (!$isNew)
			$previous = App::Db()->fetchAssoc("SELECT cpa_slug, cpa_status, cpa_image FROM content_page WHERE cpa_id = ?", [$page->getId()]);

		$this->Validate($page);
		$page->setSlug($this->ResolveSlug($page));
		$page->setCaption(PlainText::Clean($page->getCaption()));
		$page->setSummary(PlainText::Clean((string) $page->getSummary()));
		$page->setBody(ContentHtml::Sanitize(PlainText::Clean((string) $page->getBody())));
		$page->setUpdate(date('Y-m-d H:i:s'));
		$page->setUserId(Account::Current()->GetUserId());

		if ($removeImage)
			$page->setImage(null);
		if ($imageDataUrl !== null)
			$page->setImage(ImageStorage::StoreDataUrl($imageDataUrl, MediaStorage::PAGES, $page->getSlug(), self::IMAGE_MAX_WIDTH));

		// Las imágenes anteriores no se borran: la historia de cambios puede restaurarlas.
		$history = new ContentHistory();
		if (!$isNew)
			$history->Record('content_page', $page->getId());
		App::Orm()->save($page);
		if ($isNew)
			$history->RecordCreation('content_page', $page->getId());
		else
			$this->RedirectPreviousAddress($page, $previous);

		ContentHistory::MarkContentChanged();
		Profiling::EndTimer();
		return ['Id' => $page->getId(), 'Slug' => $page->getSlug(), 'Image' => $page->getImage()];
	}

	/** Imagen insertada dentro del texto. Devuelve su dirección pública. */
	public function UploadBodyImage(string $dataUrl, string $name) : array
	{
		$slug = Slug::FromCaption(pathinfo($name, PATHINFO_FILENAME), 60);
		if ($slug === '')
			$slug = 'imagen';
		$path = ImageStorage::StoreDataUrl($dataUrl, MediaStorage::PAGES, $slug, self::IMAGE_MAX_WIDTH);
		return ['Url' => App::Settings()->Content()->MediaUrl . '/' . $path];
	}

	public function DeletePage(int $pageId) : string
	{
		$page = App::Orm()->find(entities\ContentPage::class, $pageId);
		(new ContentHistory())->Record('content_page', $pageId);
		App::Orm()->delete($page);
		ContentHistory::MarkContentChanged();
		return self::OK;
	}

	private function Validate(entities\ContentPage $page) : void
	{
		if (!in_array($page->getType(), [self::TYPE_NEWS, self::TYPE_TEXT], true))
			throw new PublicException('El tipo de página no es válido.');
		if (trim((string) $page->getCaption()) === '')
			throw new PublicException('Falta el título.');
		if (\DateTime::createFromFormat('Y-m-d', (string) $page->getDate()) === false)
			throw new PublicException('La fecha no es válida.');
	}

	private function ResolveSlug(entities\ContentPage $page) : string
	{
		Profiling::BeginTimer();
		$slug = Slug::FromCaption((string) $page->getSlug());
		if ($slug === '')
			$slug = Slug::FromCaption($page->getCaption());
		if ($slug === '')
			throw new PublicException('No se pudo armar la dirección a partir del título.');

		// La institucional tiene ruta propia, pero es una página de texto como las demás.
		if ($page->getType() === self::TYPE_TEXT && !in_array(ContentRoutes::Resolve($slug), ['textPage', 'institutional'], true))
			throw new PublicException('La dirección «' . $slug . '» está reservada por el sitio.');

		$duplicates = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_page WHERE cpa_type = ? AND cpa_slug = ? AND cpa_id <> ?",
			[$page->getType(), $slug, intval($page->getId())]);
		if ($duplicates > 0)
			throw new PublicException('Ya hay otra página con la dirección «' . $slug . '».');
		Profiling::EndTimer();
		return $slug;
	}

	private function RedirectPreviousAddress(entities\ContentPage $page, array $previous) : void
	{
		if ($previous['cpa_status'] !== 'P' || $previous['cpa_slug'] === $page->getSlug())
			return;
		if ($page->getType() === self::TYPE_NEWS)
			$prefix = 'content/novedades/';
		else
			$prefix = 'content/';
		(new RedirectRegistry())->Set($prefix . $previous['cpa_slug'], '/' . $prefix . $page->getSlug());
	}
}
