<?php

namespace helena\services\backoffice;

use helena\services\common\BaseService;
use helena\services\common\AuthenticationService;
use helena\db\frontend\SignatureModel;
use helena\classes\Account;
use helena\classes\App;
use helena\services\frontend as frontendServices;

class ConfigurationService extends BaseService
{
	public function GetTransactionServer()
	{
		$dynamicServer = App::Settings()->Servers()->GetTransactionServer();
		return ['Server' => $dynamicServer->publicUrl];
	}

	public function GetConfiguration()
	{
		$userService = new AuthenticationService();
		$user = $userService->GetStatus();

		frontendServices\ConfigurationService::FilterUserSettings($user['Settings']);

		$model = new SignatureModel();
		$signatures = $model->GetSignatures();

		$mainServer = App::Settings()->Servers()->Main();
		if (!$user['Logged'])
			return array('User' => $user,
								'HomePage' =>  App::Settings()->Servers()->Home()->publicUrl,
								'MainServer' => $mainServer->publicUrl);
		else
			return array('HomePage' =>  App::Settings()->Servers()->Home()->publicUrl,
								'UseCalculated' => App::Settings()->Map()->UseCalculated,
								'UseTextures' => App::Settings()->Map()->UseTextures,
								'UseGradients' => App::Settings()->Map()->UseGradients,
								'UseGap' => App::Settings()->Map()->UseGap,
								'UsePerimeter' => App::Settings()->Map()->UsePerimeter,
								'UsePivot' => App::Settings()->Map()->UsePivot,
								'UseAnnotations' => App::Settings()->Map()->UseAnnotations,
								'ContentEnabled' => App::Settings()->Content()->Enabled,
								'Help' => App::Settings()->Help(),
								'DefaultRelocateLocation' => App::Settings()->Map()->DefaultRelocateLocation,
								'Signatures' => $signatures,
								'User' => $user,
								'MainServer' => $mainServer->publicUrl,
								'ReadonlyForMaintenance' => App::Settings()->readonlyForMaintenance,
								'ShortUrlPattern' => App::Settings()->Map()->ShortUrlPattern,
								'BasemapUrls' => App::Settings()->Map()->BasemapUrls,
								'BasemapAttributions' => App::Settings()->Map()->BasemapAttributions);
	}

	public function SetUserSetting($key, $value)
	{
		$user = Account::Current();
		$user->SetSetting($key, $value);
		return self::OK;
	}

}

