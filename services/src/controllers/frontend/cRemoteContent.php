<?php

namespace helena\controllers\frontend;

use helena\classes\App;
use helena\controllers\common\cPublicController;
use minga\framework\ErrorException;
use minga\framework\IO;
use minga\framework\Params;
use minga\framework\Performance;
use minga\framework\Request;
use minga\framework\WebConnection;

class cRemoteContent extends cPublicController
{
	/** No usa App::FlushRemoteFile porque este reemplaza la página 404 por un texto de error. */
	public function Show()
	{
		Performance::SetController('remoteContent', 'get', true);

		$transactionServer = App::Settings()->Servers()->GetTransactionServer();
		$url = $transactionServer->publicUrl . Request::GetRequestURI();

		$connection = new WebConnection();
		$connection->Initialize();
		$connection->SetHeader('INTERNAL', '1');
		$connection->SetUserAgent(Params::SafeServer('HTTP_USER_AGENT', ''));
		$response = $connection->Get($url);
		$connection->Finalize();

		if ($response->httpCode === 0)
			throw new ErrorException('No fue posible conectar con el servidor transaccional: ' . $response->error);

		$body = IO::ReadAllText($response->file);
		IO::Delete($response->file);

		if ($response->httpCode === 308)
			return App::Redirect($response->GetLocationHeader(), 301);

		return App::Response($body, $response->contentType, $response->httpCode);
	}
}
