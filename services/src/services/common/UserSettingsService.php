<?php

namespace helena\services\common;

use helena\classes\Account;
use helena\classes\UserSettingKey;

// Preferencias del usuario autenticado, compartidas por el visor y el BackOffice.
class UserSettingsService
{
	public const OK = 'OK';

	public function SetSetting($key, $value): string
	{
		Account::Current()->SetSetting(UserSettingKey::Check($key), $value);
		return self::OK;
	}
}
