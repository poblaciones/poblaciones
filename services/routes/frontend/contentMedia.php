<?php

use helena\classes\App;
use minga\framework\Request;

// Los medios están en el servidor transaccional. Las direcciones relativas (imágenes dentro de un
// artículo, carátulas en el RSS) también tienen que resolverse desde el principal.
App::$app->get(App::Settings()->Content()->MediaUrl . '/{folder}/{file}', function () {
	$transactionServer = App::Settings()->Servers()->GetTransactionServer();
	return App::Redirect($transactionServer->publicUrl . Request::GetRequestURI(), 302);
});
