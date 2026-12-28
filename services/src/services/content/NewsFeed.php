<?php

namespace helena\services\content;

/** RSS de las novedades. */
class NewsFeed
{
	private const ITEMS = 30;

	public static function Build(string $title, string $siteUrl, array $news) : string
	{
		$items = '';
		foreach (array_slice($news, 0, self::ITEMS) as $entry)
		{
			$link = $siteUrl . '/novedades/' . $entry['Slug'];
			$date = new \DateTime($entry['Date']);
			$items .= '<item><title>' . self::Escape($entry['Caption']) . '</title>'
				. '<link>' . self::Escape($link) . '</link>'
				. '<guid>' . self::Escape($link) . '</guid>'
				. '<pubDate>' . $date->format(\DateTime::RSS) . '</pubDate>'
				. '<description>' . self::Escape((string) $entry['Summary']) . '</description></item>';
		}
		return '<?xml version="1.0" encoding="UTF-8"?><rss version="2.0"><channel>'
			. '<title>' . self::Escape($title) . '</title>'
			. '<link>' . self::Escape($siteUrl . '/novedades') . '</link>'
			. '<description>Novedades</description><language>es</language>'
			. $items . '</channel></rss>';
	}

	private static function Escape(string $text) : string
	{
		return htmlspecialchars($text, ENT_XML1 | ENT_QUOTES, 'UTF-8');
	}
}
