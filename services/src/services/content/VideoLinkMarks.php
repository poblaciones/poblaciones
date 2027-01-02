<?php

namespace helena\services\content;

use helena\classes\App;

/**
 * Los textos de un video importado llevan marcas en lugar de direcciones, porque estas no se conocen al producirlo.
 * Se guardan con la marca y se reemplazan al mostrarlos. El equivalente para studio es classes/linkMarks.js.
 */
class VideoLinkMarks
{
	private const OWN = '{enlace_video}';
	private const LONG = '{enlace_video_largo}';
	private const TEXTS = ['Summary', 'Description', 'Credits'];

	/** @param array $video una fila de VideoModel: LongSlug solo viene cuando el video largo está publicado. */
	public static function ApplyTo(array $video) : array
	{
		$longAddress = null;
		if ($video['LongSlug'] !== null)
			$longAddress = self::Address($video['LongSlug']);
		foreach (self::TEXTS as $property)
			$video[$property] = self::Replace((string) $video[$property], self::Address($video['Slug']), $longAddress);
		return $video;
	}

	/** Sin video largo publicado se omite el renglón que lleva su marca. */
	public static function Replace(string $text, string $address, ?string $longAddress) : string
	{
		if ($longAddress !== null)
			$text = str_replace(self::LONG, $longAddress, $text);
		else
			$text = self::WithoutLinesWith(self::LONG, $text);
		return str_replace(self::OWN, $address, $text);
	}

	private static function WithoutLinesWith(string $mark, string $text) : string
	{
		if (!str_contains($text, $mark))
			return $text;
		$lines = array_filter(explode("\n", $text), fn($line) => !str_contains($line, $mark));
		return trim(preg_replace("/\n{3,}/", "\n\n", implode("\n", $lines)));
	}

	private static function Address(string $slug) : string
	{
		return App::AbsoluteUrl(App::Settings()->Content()->BasePath . '/video/' . $slug);
	}
}
