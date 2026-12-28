<?php

namespace helena\controllers\admins;

use helena\controllers\common\cPublicController;

class cStudio extends cPublicController
{
	public function Show()
	{
		return $this->Render('studio.html.twig');
	}
}
