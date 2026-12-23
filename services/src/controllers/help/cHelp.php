<?php

namespace helena\controllers\help;

use helena\classes\App;
use helena\classes\help\HelpAccess;
use helena\classes\help\HelpAudience;
use helena\classes\help\HelpCardRanking;
use helena\classes\help\HelpDestinations;
use helena\classes\help\HelpExport;
use helena\classes\help\HelpNode;
use helena\classes\help\HelpPage;
use helena\classes\help\HelpSite;
use helena\classes\help\HelpTokens;
use minga\framework\Crawlers;
use minga\framework\Params;
use minga\framework\PublicException;
use Symfony\Component\HttpFoundation\BinaryFileResponse;
use Symfony\Component\HttpFoundation\ResponseHeaderBag;

/**
 * La ayuda del sitio (`/ayuda`). Las escrituras del editor están en `cHelpEdit`.
 */
class cHelp
{
	private HelpSite $site;

	public function __construct()
	{
		$this->site = HelpSite::FromContext();
	}

	public function Show()
	{
		if (HelpAccess::IsContentServer() == false)
			return $this->RedirectToContentServer();

		if (isset($_GET['index']))
			return $this->SearchIndex();
		if (isset($_GET['image']))
			return $this->Image((string)Params::SafeGet('image'));
		if (isset($_GET['goto']))
			return $this->Goto((string)Params::SafeGet('goto'));
		if (isset($_GET['enter']))
			return $this->Enter((string)Params::SafeGet('enter'));
		if (isset($_GET['export']))
			return $this->Export();
		if (isset($_GET['changes']))
			return $this->Changes();
		if (isset($_GET['statistics']))
			return $this->Statistics((string)Params::SafeGet('statistics'));

		$path = $this->site->Urls()->PathOf($this->RequestPath());
		if ($path === null)
			return $this->NotFound();
		if ($path == '')
			return $this->Home();
		return $this->Article($path);
	}

	public function Post()
	{
		if (HelpAccess::IsContentServer() == false)
			throw new PublicException('La ayuda no se publica en este servidor.');

		if (isset($_GET['rate']))
			return $this->Rate();
		if (isset($_GET['card']))
			return $this->Card();
		if (isset($_GET['read']))
			return $this->Read();

		$editor = new cHelpEdit($this->site);
		return $editor->Post();
	}

	private function Home()
	{
		$now = new \DateTimeImmutable();
		$page = $this->site->Page($this->Audience(), $now);
		$ranked = $this->RankedCards($page, $now);
		if ($this->CountsUse())
			$this->site->CardStats()->RecordExposures(array_column(array_slice($ranked, 0, HelpCardRanking::VisibleCount), 'key'), $now);

		$values = $this->CommonValues();
		$values['modules'] = $ranked;
		$values['visible_count'] = HelpCardRanking::VisibleCount;
		$values['card_url'] = $this->site->Urls()->Action('card');
		$values['page_title'] = 'Ayuda';
		$values['description'] = 'Guías para consultar información y crear mapas en Poblaciones.';
		$values['canonical_url'] = App::AbsoluteUrl($this->site->Urls()->Home());
		return App::Render('helpHome.html.twig', $values);
	}

	private function Article(string $path)
	{
		$audience = $this->Audience();
		$now = new \DateTimeImmutable();
		$page = $this->site->Page($audience, $now);
		$library = $this->site->Library();
		$node = $library->Find($path);
		if ($node === null || $library->IsVisible($node, $audience) == false)
			return $this->NotFound();
		if ($node->IsGroup())
			return $this->RedirectToFirstEntry($node, $page);

		// Un fragmento se pide por adelantado: su lectura la informa el navegador cuando ocurre (`Read`).
		$isFragment = isset($_GET['fragment']);
		if ($this->CountsUse() && $isFragment == false)
			$this->site->ReadStats()->Record($node->Path(), $now);

		$article = $page->Article($node);
		$document = $library->Document($node);
		$values = $this->CommonValues();
		$values['article'] = $article;
		$values['help_tree'] = $page->Tree($node);
		$values['goto'] = $this->GotoButton($document->GotoKey());
		$values['rate_url'] = $this->site->Urls()->Action('rate');
		$values['read_url'] = $this->site->Urls()->Action('read');
		$values['editor'] = null;
		if (HelpAccess::CanEdit())
			$values['editor'] = $page->EditorData($node, new HelpDestinations());
		$values['page_title'] = $article['title'] . ' · Ayuda';
		$values['description'] = $this->site->Markup()->PlainText($document->Summary());
		$values['canonical_url'] = App::AbsoluteUrl($this->site->Urls()->Page($node->Path()));
		if ($isFragment)
			return App::Render('helpArticleBody.html.twig', $values);
		return App::Render('helpArticle.html.twig', $values);
	}

	private function CommonValues() : array
	{
		$canEdit = HelpAccess::CanEdit();
		$values = [
			'can_edit' => $canEdit,
			'csrf_token' => '',
			'help_home_url' => $this->site->Urls()->Home(),
			'help_index_url' => $this->site->Urls()->SearchIndex($this->site->Library()->Version()),
			'export_url' => $this->site->Urls()->Action('export'),
			'request_edit_url' => App::Settings()->Servers()->GetTransactionServer()->publicUrl
				. '/services/help/RequestEdit',
			'asset_version' => $this->AssetVersion(),
			'asset_modules' => $this->AssetModules(),
			'noindex' => false,
		];
		if ($canEdit)
		{
			$values['csrf_token'] = HelpAccess::CsrfToken();
			$values['noindex'] = true;
		}
		return $values;
	}

	private function AssetVersion() : int
	{
		$folder = $this->AssetFolder();
		$version = (int)filemtime($folder . '/help.css');
		foreach ($this->AssetModules() as $module)
		{
			$version = max($version, (int)filemtime($folder . '/' . $module));
		}
		return $version;
	}

	/** Los módulos que importa `main.js`: la plantilla les agrega la versión con un mapa de importaciones.
	 * @return string[] */
	private function AssetModules() : array
	{
		$folder = $this->AssetFolder();
		$modules = ['main.js'];
		foreach (glob($folder . '/{core,help}/*.js', GLOB_BRACE) as $file)
		{
			$modules[] = substr($file, strlen($folder) + 1);
		}
		return $modules;
	}

	private function AssetFolder() : string
	{
		return App::Settings()->rootPath . '/web/static/help';
	}

	private function Audience() : HelpAudience
	{
		if (HelpAccess::CanEdit())
			return HelpAudience::Administration();
		return HelpAudience::Public();
	}

	/**
	 * Las lecturas y el uso de las fichas los cuentan los visitantes: ni quienes editan ni los buscadores.
	 */
	private function CountsUse() : bool
	{
		return HelpAccess::CanEdit() == false && Crawlers::UserAgentIsCrawler() == false;
	}

	private function RequestPath() : string
	{
		return rawurldecode((string)parse_url((string)Params::SafeServer('REQUEST_URI'), PHP_URL_PATH));
	}

	private function NotFound()
	{
		return App::NotFoundResponse('El artículo de ayuda solicitado no existe.');
	}

	private function RedirectToContentServer()
	{
		$url = App::Settings()->Servers()->Main()->publicUrl . (string)Params::SafeServer('REQUEST_URI');
		return App::Redirect($url);
	}

	private function RedirectToFirstEntry(HelpNode $group, HelpPage $page)
	{
		$entry = $page->FirstVisibleEntry($group);
		if ($entry === null)
			return $this->NotFound();
		return App::Redirect($this->site->Urls()->Page($entry->Path()));
	}

	private function SearchIndex()
	{
		$entries = $this->site->SearchIndex()->Entries($this->Audience());
		$response = App::Json(['entries' => $entries]);
		$response->headers->set('Cache-Control', 'private, max-age=31536000');
		return $response;
	}

	private function Image(string $requested)
	{
		$position = strrpos($requested, '/');
		if ($position === false)
			return $this->NotFound();
		$library = $this->site->Library();
		$node = $library->Find(substr($requested, 0, $position));
		$file = substr($requested, $position + 1);
		if ($node === null || $library->IsVisible($node, $this->Audience()) == false
			|| preg_match('/^[a-z0-9][a-z0-9-]*\.(png|jpg|jpeg|webp)$/', $file) !== 1)
			return $this->NotFound();
		$localFile = $library->ImageFile($node, $file);
		if (file_exists($localFile) == false)
			return $this->NotFound();
		$response = new BinaryFileResponse($localFile);
		$response->headers->set('Cache-Control', 'public, max-age=31536000, immutable');
		return $response;
	}

	private function Goto(string $key)
	{
		$destinations = new HelpDestinations();
		if ($destinations->Has($key) == false)
			return $this->NotFound();
		return App::Redirect(App::AbsoluteUrl($destinations->Path($key)));
	}

	private function GotoButton(string $key) : ?array
	{
		$destinations = new HelpDestinations();
		if ($destinations->Has($key) == false)
			return null;
		return ['text' => $destinations->Text($key), 'url' => $this->site->Urls()->Goto($key)];
	}

	private function Enter(string $token)
	{
		HelpAccess::AcceptEditToken($token);
		return App::Redirect($this->site->Urls()->Page((string)$this->site->Urls()->PathOf($this->RequestPath())));
	}

	private function Export()
	{
		if (HelpAccess::CanEdit() == false)
			return App::ForbiddenResponse();
		$export = new HelpExport($this->site->Publication());
		$response = new BinaryFileResponse($export->CreateZip());
		$response->setContentDisposition(ResponseHeaderBag::DISPOSITION_ATTACHMENT, 'ayuda_' . date('Y-m-d') . '.zip');
		$response->deleteFileAfterSend(true);
		return $response;
	}

	/** La consulta antes de publicar una versión de la ayuda. Es pública porque quien publica no tiene sesión en el sitio. */
	private function Changes()
	{
		$publication = $this->site->Publication();
		return App::Json(['changed' => $publication->Changed(), 'removed' => $publication->Removed()]);
	}

	/**
	 * Las estadísticas para la administración del transaccional, que las pide con un pase.
	 */
	private function Statistics(string $token)
	{
		if (HelpAccess::VerifyRemoteToken($token, HelpTokens::StatisticsPurpose) == '')
			return App::ForbiddenResponse();
		return App::Json($this->site->Statistics()->Report(new \DateTimeImmutable()));
	}

	private function Rate()
	{
		$path = (string)Params::SafePost('path');
		$library = $this->site->Library();
		$node = $library->Find($path);
		if ($node === null || $node->IsPage() == false || $library->IsVisible($node, HelpAudience::Public()) == false)
			throw new PublicException('El artículo valorado no existe.');
		$now = new \DateTimeImmutable();
		$visitor = hash('sha256', (string)Params::SafeServer('REMOTE_ADDR') . '|' . App::Settings()->storagePath);
		$feedback = $this->site->Feedback();
		if ($feedback->CanAccept($visitor, $now) == false)
			throw new PublicException('Se recibieron muchas respuestas desde esta conexión. Intente de nuevo en una hora.');
		if (Params::SafePost('useful') == '1')
			$feedback->AddUseful($path, $visitor, '', $now);
		else
			$feedback->AddNotUseful($path, (string)Params::SafePost('comment'), $visitor, '', $now);
		return App::Json(['isOK' => true]);
	}

	private function Read()
	{
		$path = (string)Params::SafePost('path');
		$library = $this->site->Library();
		$node = $library->Find($path);
		if ($node === null || $node->IsPage() == false || $library->IsVisible($node, HelpAudience::Public()) == false)
			throw new PublicException('El artículo leído no existe.');
		if ($this->CountsUse())
			$this->site->ReadStats()->Record($path, new \DateTimeImmutable());
		return App::Json(['isOK' => true]);
	}

	/**
	 * Registra el uso de las fichas de la portada: `more` (se pidió «Ver más») o `click` (se eligió una ficha).
	 */
	private function Card()
	{
		$kind = (string)Params::SafePost('kind');
		if ($kind != 'more' && $kind != 'click')
			throw new PublicException('El uso de la ficha indicado no existe.');
		if ($this->CountsUse())
			$this->RecordCardUse($kind, (string)Params::SafePost('key'));
		return App::Json(['isOK' => true]);
	}

	private function RecordCardUse(string $kind, string $key) : void
	{
		$now = new \DateTimeImmutable();
		$keys = array_column($this->RankedCards($this->site->Page(HelpAudience::Public(), $now), $now), 'key');
		$stats = $this->site->CardStats();
		if ($kind == 'more')
			$stats->RecordExposures(array_slice($keys, HelpCardRanking::VisibleCount), $now);
		else if (in_array($key, $keys, true))
			$stats->RecordClick($key, $now);
		else
			throw new PublicException('La ficha indicada no existe.');
	}

	private function RankedCards(HelpPage $page, \DateTimeImmutable $now) : array
	{
		$ranking = new HelpCardRanking();
		return $ranking->Order($page->Home(), $this->site->CardStats()->Totals($now));
	}
}
