<?php

namespace helena\controllers\frontend;

use helena\classes\App;
use helena\controllers\common\cPublicController;
use helena\services\content\ContentPageMetadata;
use helena\services\content\ContentRoutes;
use helena\services\content\RedirectFinder;
use minga\framework\Params;
use minga\framework\Request;

class cContent extends cPublicController
{
	public function Show()
	{
		if (App::Settings()->Content()->OnlyForAdministrators)
			return $this->ShowRestricted();

		$basePath = App::Settings()->Content()->BasePath;
		$requestPath = Request::GetRequestURI(true);
		$relativePath = ContentRoutes::GetRelativePath($requestPath, $basePath);
		$page = ContentRoutes::Resolve($relativePath);

		$metadata = null;
		if ($page !== null)
			$metadata = (new ContentPageMetadata())->Describe($page, $relativePath);

		if ($metadata === null)
		{
			$target = RedirectFinder::Find($requestPath, Params::SafeServer('QUERY_STRING'));
			if ($target !== null)
				return RedirectFinder::PermanentRedirect($target);
		}

		$this->AddMetadataValues($metadata);
		$canonicalPath = $requestPath;
		if ($page !== null)
			$canonicalPath = $basePath . '/' . ContentRoutes::GetCanonicalPath($page, $relativePath);
		$response = $this->RenderPage($canonicalPath, false);
		if ($metadata === null)
			$response->setStatusCode(404);
		return $response;
	}

	// El servidor principal pide esta página sin la sesión de quien navega: no lleva datos de ninguna.
	// Quién la puede ver se decide en cada servicio que consulta.
	private function ShowRestricted()
	{
		$this->AddMetadataValues(['Title' => null, 'Description' => '', 'Image' => null, 'Index' => false,
			'NoScript' => '', 'StructuredData' => null]);
		return $this->RenderPage(App::Settings()->Content()->BasePath, true);
	}

	private function RenderPage(string $canonicalPath, bool $isRestricted)
	{
		$this->AddValue('canonical_url', App::AbsoluteUrl($canonicalPath));
		$this->AddValue('base_path', App::Settings()->Content()->BasePath);
		$this->AddValue('server_url', App::Settings()->Servers()->GetTransactionServer()->publicUrl);
		$this->AddValue('restricted', intval($isRestricted));
		return $this->Render('content.html.twig');
	}

	private function AddMetadataValues(?array $metadata) : void
	{
		$found = $metadata !== null;
		if (!$found)
			$metadata = ['Title' => 'Página no encontrada', 'Description' => '', 'Image' => null, 'Index' => false,
				'NoScript' => '', 'StructuredData' => null];

		$pageTitle = 'Poblaciones';
		if ($metadata['Title'] !== null)
			$pageTitle = $metadata['Title'] . ' | Poblaciones';
		$image = $metadata['Image'];
		if ($image === null)
			$image = App::AbsoluteUrl('/static/img/og.png');
		if ($metadata['Index'])
			$robots = 'index, follow';
		else
			$robots = 'noindex';
		$structuredData = '';
		if ($metadata['StructuredData'] !== null)
			$structuredData = json_encode($metadata['StructuredData'], JSON_HEX_TAG | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);

		$this->AddValue('application_name', 'Poblaciones');
		$this->AddValue('page_title', $pageTitle);
		$this->AddValue('description', $metadata['Description']);
		$this->AddValue('image', $image);
		$this->AddValue('robots', $robots);
		// El cuerpo ya se guarda saneado (ContentHtml).
		$this->AddValue('noscript_body', $metadata['NoScript']);
		$this->AddValue('structured_data', $structuredData);
	}
}
