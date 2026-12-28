<?php

namespace helena\classes\settings;

use minga\framework\Str;
use minga\framework\settings\Settings;

class LocalSettings extends Settings
{
	private static $map = NULL;
	private static $cache = NULL;
	private static $shard = NULL;
	private static $limits = NULL;
	private static $help = NULL;
	private static $suggestions = NULL;
	private static $mcp = NULL;
	private static $content = NULL;

	public function Map()
	{
		if (self::$map == NULL)
			self::$map = new MapSettings();

		return self::$map;
	}


	public function Suggestions()
	{
		if (self::$suggestions == NULL)
			self::$suggestions = new SuggestionsSettings();

		return self::$suggestions;
	}
	public function Mcp() : McpSettings
	{
		if (self::$mcp == NULL)
			self::$mcp = new McpSettings();

		return self::$mcp;
	}

	public function Content() : ContentSettings
	{
		if (self::$content == NULL)
			self::$content = new ContentSettings();

		return self::$content;
	}

	public function ServiceCache()
	{
		if (self::$cache == NULL)
			self::$cache = new ServiceCacheSettings();

		return self::$cache;
	}



	public function Help()
	{
		if (self::$help == NULL)
			self::$help = new HelpSettings();

		return self::$help;
	}

	public function Shard()
	{
		if (self::$shard == NULL)
			self::$shard = new ShardSettings();

		return self::$shard;
	}


	public function MapLimits(): LocalMonitorLimits
	{
		if (self::$limits == NULL)
			self::$limits = new LocalMonitorLimits();

		return self::$limits;
	}

}
