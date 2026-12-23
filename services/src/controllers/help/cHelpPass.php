<?php

namespace helena\controllers\help;

use helena\classes\App;
use helena\classes\help\HelpSite;
use helena\classes\help\HelpTokens;
use helena\classes\Session;
use minga\framework\Params;

/**
 * Los pases de la ayuda, en el servidor transaccional (ver `HelpTokens`).
 */
class cHelpPass
{
	public static function RequestEdit()
	{
		$main = App::Settings()->Servers()->Main()->publicUrl;
		if (Session::IsAuthenticated() == false)
		{
			$self = App::AbsoluteUrl('/services/help/RequestEdit', true);
			return App::Redirect(App::AbsoluteUrl('/authenticate/login', true) . '?ask=1&to=' . rawurlencode($self));
		}
		if (Session::IsSiteEditor() == false)
			return App::ForbiddenResponse('Su usuario no tiene permiso para editar la ayuda.');
		if ($main == App::Settings()->Servers()->GetTransactionServer()->publicUrl)
			return App::Redirect($main . '/ayuda');
		$token = HelpSite::FromContext()->Tokens()->Issue(Session::GetCurrentUser()->user, HelpTokens::EditPurpose, time());
		return App::Redirect($main . '/ayuda?enter=' . $token);
	}

	public static function VerifyToken()
	{
		$user = HelpSite::FromContext()->Tokens()->Consume((string)Params::SafeGet('token'), (string)Params::SafeGet('purpose'), time());
		return App::Json(['user' => $user]);
	}
}
