<?php

namespace helena\services\content;

use helena\db\content\PublicWorkModel;
use helena\db\content\SiteMapModel;

/** Mapa del sitio: un índice y un archivo por tipo, para no superar el máximo de direcciones por archivo. */
class SiteMapService
{
	private const SECTIONS = ['paginas', 'cartografias', 'delimitaciones', 'lugares', 'videos', 'autores'];
	private const NAMESPACE = 'http://www.sitemaps.org/schemas/sitemap/0.9';

	public function BuildIndex(string $siteUrl) : string
	{
		$addresses = [];
		foreach (self::SECTIONS as $section)
			$addresses[] = $siteUrl . '/sitemap-' . $section . '.xml';
		return self::BuildXml('sitemapindex', 'sitemap', $addresses);
	}

	/** Devuelve null si el tipo no existe. */
	public function BuildSection(string $section, string $siteUrl) : ?string
	{
		if (!in_array($section, self::SECTIONS, true))
			return null;
		$addresses = [];
		foreach ($this->GetPaths($section) as $path)
		{
			if ($path === '')
				$addresses[] = $siteUrl;
			else
				$addresses[] = $siteUrl . '/' . $path;
		}
		return self::BuildXml('urlset', 'url', $addresses);
	}

	private function GetPaths(string $section) : array
	{
		$model = new SiteMapModel();
		switch ($section)
		{
			case 'paginas':
				$paths = ['', 'catalogo', 'catalogo/delimitaciones', 'linea-de-tiempo', 'novedades', 'contacto', 'suscribirse'];
				return array_merge($paths, $model->TextPageSlugs(), self::Prefixed('tema/', $model->TopicSlugs()),
					self::Prefixed('novedades/', $model->NewsSlugs()));
			case 'cartografias':
				return self::Prefixed('cartografia/', $model->IndexedWorkIds());
			case 'delimitaciones':
				return self::Prefixed('delimitacion/', $model->PublicBoundaryIds());
			case 'lugares':
				return self::Prefixed('lugar/', $model->PlaceItemIds());
			case 'videos':
				return self::Prefixed('video/', $model->VideoSlugs());
			default:
				return self::Prefixed('autor/', $this->GetIndexedAuthorSlugs());
		}
	}

	private function GetIndexedAuthorSlugs() : array
	{
		$slugs = [];
		foreach ((new PublicWorkModel())->PublicAuthorships() as $work)
		{
			if (intval($work['IsIndexed']) === 1)
			{
				foreach (AuthorNames::Split($work['Authors']) as $name)
				{
					$slug = Slug::FromCaption($name);
					if ($slug !== '')
						$slugs[$slug] = $slug;
				}
			}
		}
		return array_values($slugs);
	}

	private static function Prefixed(string $prefix, array $values) : array
	{
		$paths = [];
		foreach ($values as $value)
			$paths[] = $prefix . $value;
		return $paths;
	}

	private static function BuildXml(string $root, string $element, array $addresses) : string
	{
		$xml = '<?xml version="1.0" encoding="UTF-8"?>' . "\n" . '<' . $root . ' xmlns="' . self::NAMESPACE . '">' . "\n";
		foreach ($addresses as $address)
			$xml .= '<' . $element . '><loc>' . htmlspecialchars($address, ENT_XML1) . '</loc></' . $element . ">\n";
		return $xml . '</' . $root . ">\n";
	}
}
