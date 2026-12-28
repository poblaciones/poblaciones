<?php

namespace helena\services\content;

use helena\classes\App;
use minga\framework\HtmlFilter;

/** Saneado del cuerpo de novedades y páginas. */
class ContentHtml
{
	private const ALLOWED_TAGS = 'p,h2,h3,h4,ul,ol,li,b,i,s,em,strong,br,blockquote,a[href],img[src|alt|width|height],figure,figcaption';

	public static function Sanitize(string $html) : string
	{
		$config = HtmlFilter::DefaultConfig();
		$config->set('HTML.DefinitionID', 'content-body');
		$config->set('HTML.DefinitionRev', 1);
		$config->set('HTML.Allowed', self::ALLOWED_TAGS);
		$config->set('URI.AllowedSchemes', ['http' => true, 'https' => true, 'mailto' => true]);
		// Pedir la definición cierra la configuración: las directivas van antes.
		$definition = $config->maybeGetRawHTMLDefinition();
		if ($definition !== null)
		{
			$definition->addElement('figure', 'Block', 'Flow', 'Common');
			$definition->addElement('figcaption', 'Block', 'Flow', 'Common');
		}

		$purifier = new \HTMLPurifier($config);
		return trim(self::RemoveExternalImages($purifier->purify($html)));
	}

	/** Los textos de los metadatos traen HTML básico o, los más antiguos, solo saltos de línea. */
	public static function FromMetadata(?string $text) : ?string
	{
		if ($text === null || trim($text) === '')
			return null;
		if (strip_tags($text) === $text)
			return nl2br(htmlspecialchars(trim($text), ENT_QUOTES | ENT_HTML5, 'UTF-8'), false);
		return self::Sanitize($text);
	}

	/** Las imágenes de un artículo se suben a la carpeta de medios: no se enlazan de otros sitios. */
	private static function RemoveExternalImages(string $html) : string
	{
		$mediaPrefix = App::Settings()->Content()->MediaUrl . '/';
		return preg_replace_callback('/<img [^>]*>/', function (array $matches) use ($mediaPrefix) {
			if (preg_match('/ src="([^"]*)"/', $matches[0], $source) === 1 && str_starts_with($source[1], $mediaPrefix))
				return $matches[0];
			return '';
		}, $html);
	}
}
