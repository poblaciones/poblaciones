<?php

namespace helena\controllers\frontend;

use helena\classes\App;
use helena\controllers\common\cPublicController;
use helena\services\content\RedirectFinder;
use minga\framework\Params;
use minga\framework\Request;

/** Direcciones que no pertenecen a ninguna ruta: las del sitio anterior se redirigen. */
class cLegacyAddress extends cPublicController
{
	public function Show()
	{
		$target = RedirectFinder::Find(Request::GetRequestURI(true), Params::SafeServer('QUERY_STRING'));
		if ($target === null)
			return App::NotFoundResponse();
		return RedirectFinder::PermanentRedirect($target);
	}
}
