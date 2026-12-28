<?php

namespace helena\services\studio;

use helena\classes\App;

/** Redirecciones que se crean solas al cambiar la dirección de algo publicado. */
class RedirectRegistry
{
	public function Set(string $source, string $target) : void
	{
		$normalizedSource = StudioLinkService::NormalizeSource($source);
		$normalizedTarget = StudioLinkService::NormalizeSource($target);
		// Si la dirección nueva ya redirigía a otra, quedaría un ciclo.
		App::Db()->exec("DELETE FROM content_redirect WHERE crd_source IN (?, ?)", [$normalizedSource, $normalizedTarget]);
		// Las que llevaban a la dirección anterior pasan a la nueva, para no encadenar saltos.
		App::Db()->exec("UPDATE content_redirect SET crd_target = ? WHERE crd_target = ?", [$target, '/' . $normalizedSource]);
		App::Db()->exec("INSERT INTO content_redirect (crd_source, crd_target) VALUES (?, ?)", [$normalizedSource, $target]);
	}
}
