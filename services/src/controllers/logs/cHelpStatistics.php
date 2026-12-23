<?php

namespace helena\controllers\logs;

use helena\classes\App;
use helena\classes\help\HelpSite;
use helena\classes\help\HelpTokens;
use helena\classes\Menu;
use helena\classes\Session;
use helena\controllers\common\cController;
use minga\framework\IO;
use minga\framework\PublicException;
use minga\framework\WebConnection;

class cHelpStatistics extends cController
{
	public function Show()
	{
		if ($app = Session::CheckIsMegaUser())
			return $app;

		Menu::RegisterAdmin($this->templateValues);

		$report = $this->ReadReport();
		$this->AddValue('pages', $report['pages']);
		$this->AddValue('comments', $report['comments']);
		$this->AddValue('help_url', App::Settings()->Servers()->Main()->publicUrl);
		$this->title = 'Ayuda';

		return $this->Render('helpStatistics.html.twig');
	}

	private function ReadReport() : array
	{
		$site = HelpSite::FromContext();
		$main = App::Settings()->Servers()->Main()->publicUrl;
		if ($main == App::Settings()->Servers()->GetTransactionServer()->publicUrl)
			return $site->Statistics()->Report(new \DateTimeImmutable());
		$token = $site->Tokens()->Issue(Session::GetCurrentUser()->user, HelpTokens::StatisticsPurpose, time());
		return $this->ReadRemoteReport($main . '/ayuda?statistics=' . $token);
	}

	private function ReadRemoteReport(string $url) : array
	{
		$connection = new WebConnection();
		$connection->Initialize();
		$response = $connection->Get($url);
		$connection->Finalize();
		$report = IO::ReadJson($response->file);
		IO::Delete($response->file);
		if (isset($report['pages']) == false)
			throw new PublicException('El servidor de la ayuda no entregó las estadísticas.');
		return $report;
	}
}
