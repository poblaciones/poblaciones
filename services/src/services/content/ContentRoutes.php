<?php

namespace helena\services\content;

/** Direcciones del sitio. Deben coincidir con frontend/src/content/router/routes.js. */
class ContentRoutes
{
	private const ID = '[0-9]+';
	private const SLUG = '[a-z0-9]+(?:-[a-z0-9]+)*';

	private static function GetPatterns() : array
	{
		$id = self::ID;
		$slug = self::SLUG;
		return [
			'home' => '',
			'work' => "cartografia/$id",
			'boundary' => "delimitacion/$id",
			// El segundo segmento es una edición o un tema.
			'place' => "lugar/$id(?:/$slug){0,2}",
			'placeList' => "lugares/$slug/$id(?:/$slug)?",
			'video' => "video/$slug",
			'topic' => "tema/$slug",
			'collection' => "explorar/(?:$slug|(?:type|topic):$slug)",
			'author' => "autor/$slug",
			'institution' => "institucion/$slug",
			'search' => 'buscar',
			'catalog' => 'catalogo(?:/delimitaciones)?',
			'timeline' => 'linea-de-tiempo',
			'news' => "novedades(?:/$slug)?",
			'institutional' => 'institucional',
			'contact' => 'contacto',
			'subscribe' => 'suscribirse',
			'preview' => 'vista-previa',
			// Va última: toma cualquier segmento que no haya coincidido antes.
			'textPage' => $slug
		];
	}

	/** Devuelve el nombre de la página, o null. $relativePath va sin la base del sitio ni parámetros. */
	public static function Resolve(string $relativePath) : ?string
	{
		$path = trim($relativePath, '/');
		foreach (self::GetPatterns() as $page => $pattern)
		{
			if (preg_match('#^(?:' . $pattern . ')$#D', $path) === 1)
				return $page;
		}
		return null;
	}

	/** Las fichas de lugar de otros años apuntan, para los buscadores, a la del año más reciente. */
	public static function GetCanonicalPath(string $page, string $relativePath) : string
	{
		$segments = explode('/', trim($relativePath, '/'));
		if ($page === 'placeList')
			$segments = array_slice($segments, 0, 3);
		if ($page === 'place')
		{
			$withoutYear = [];
			foreach ($segments as $position => $segment)
			{
				if ($position < 2 || preg_match('/^(19|20)\d\d$/D', $segment) !== 1)
					$withoutYear[] = $segment;
			}
			$segments = $withoutYear;
		}
		return implode('/', $segments);
	}

	public static function GetRelativePath(string $requestPath, string $basePath) : string
	{
		return trim(substr($requestPath, strlen($basePath)), '/');
	}
}
