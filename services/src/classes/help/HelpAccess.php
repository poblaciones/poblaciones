<?php

namespace helena\classes\help;

use helena\classes\Account;
use helena\classes\App;
use helena\classes\Session;
use minga\framework\IO;
use minga\framework\PhpSession;
use minga\framework\PublicException;
use minga\framework\WebConnection;

/** Quién edita la ayuda. Si el servidor principal es una cáscara, confirma la identidad con el transaccional (HelpTokens). */
final class HelpAccess
{
	private const GrantKey = 'HelpEditorGrant';
	private const CsrfKey = 'HelpCsrfToken';
	private const GrantSeconds = 8 * 3600;

	public static function IsTransactionServer() : bool
	{
		return App::Settings()->Servers()->IsTransactionServerRequest();
	}

	/**
	 * Falso en el transaccional de una instalación con cáscara: ahí no se publica la ayuda.
	 */
	public static function IsContentServer() : bool
	{
		$servers = App::Settings()->Servers();
		if ($servers->Main()->publicUrl == $servers->GetTransactionServer()->publicUrl)
			return true;
		return self::IsTransactionServer() == false;
	}

	public static function CanEdit() : bool
	{
		if (self::IsTransactionServer())
			return Session::IsSiteEditor();
		$grant = PhpSession::GetSessionValue(self::GrantKey);
		return $grant !== null && $grant !== '' && $grant['expires'] > time();
	}

	public static function CurrentUser() : string
	{
		return Account::Current()->user;
	}

	/**
	 * En la cáscara: habilita la edición en la sesión si el transaccional reconoce el pase.
	 */
	public static function AcceptEditToken(string $token) : void
	{
		$user = self::VerifyRemoteToken($token, HelpTokens::EditPurpose);
		if ($user == '')
			throw new PublicException('El pase de edición venció. Vuelva a ingresar desde «Editar la ayuda».');
		PhpSession::SetSessionValue(self::GrantKey, ['user' => $user, 'expires' => time() + self::GrantSeconds]);
	}

	public static function VerifyRemoteToken(string $token, string $purpose) : string
	{
		$url = App::Settings()->Servers()->GetTransactionServer()->publicUrl . '/services/help/VerifyToken?purpose='
			. rawurlencode($purpose) . '&token=' . rawurlencode($token);
		$connection = new WebConnection();
		$connection->Initialize();
		$response = $connection->Get($url);
		$connection->Finalize();
		$result = IO::ReadJson($response->file);
		IO::Delete($response->file);
		return (string)$result['user'];
	}

	/** El servidor acepta pedidos con credenciales de cualquier origen: las escrituras exigen además esta clave. */
	public static function CsrfToken() : string
	{
		$token = PhpSession::GetSessionValue(self::CsrfKey);
		if ($token === null || $token === '')
		{
			$token = bin2hex(random_bytes(32));
			PhpSession::SetSessionValue(self::CsrfKey, $token);
		}
		return $token;
	}

	public static function CheckWrite(string $csrfToken) : void
	{
		if (self::CanEdit() == false)
			throw new PublicException('Su usuario no puede editar la ayuda, o la habilitación venció.');
		if (hash_equals(self::CsrfToken(), $csrfToken) == false)
			throw new PublicException('La página venció. Recárguela antes de guardar.');
	}
}
