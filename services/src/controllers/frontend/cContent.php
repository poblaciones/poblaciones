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
				return $this->PermanentRedirect($target);
		}

		$this->AddMetadataValues($metadata);
		$this->AddValue('canonical_url', App::AbsoluteUrl($requestPath));
		$this->AddValue('base_path', $basePath);
		$this->AddValue('server_url', App::Settings()->Servers()->GetTransactionServer()->publicUrl);

		$response = $this->Render('content.html.twig');
		if ($metadata === null)
			$response->setStatusCode(404);
		return $response;
	}

	private function PermanentRedirect(string $target)
	{
		// El servidor principal sigue solo los 301: con 308 la redirección le llega para reenviarla.
		if (Params::SafeServer('HTTP_INTERNAL') === '1')
			return App::Redirect($target, 308);
		return App::Redirect($target, 301);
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
