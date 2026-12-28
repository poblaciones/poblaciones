<?php

namespace helena\services\content\calculation;

use helena\classes\StateBag;

class ContentStateBag extends StateBag
{
	public static function Create() : ContentStateBag
	{
		$ret = new ContentStateBag();
		$ret->Initialize();
		return $ret;
	}

	public static function Load(string $key) : ContentStateBag
	{
		$ret = new ContentStateBag();
		$ret->LoadFromKey($key);
		return $ret;
	}
}
