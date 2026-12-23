<?php

namespace helena\classes\help;

use minga\framework\Context;

/** Las piezas de la ayuda armadas sobre sus dos carpetas: la de las fuentes (`help/`) y la del almacenamiento (lecturas, valoraciones y pases de edición). */
final class HelpSite
{
	private string $contentFolder;
	private string $storageFolder;
	private HelpLibrary $library;
	private HelpUrls $urls;
	private HelpMarkup $markup;

	public function __construct(string $contentFolder, string $storageFolder)
	{
		$this->contentFolder = $contentFolder;
		$this->storageFolder = $storageFolder;
		$this->library = new HelpLibrary($contentFolder);
		$this->urls = new HelpUrls();
		$this->markup = new HelpMarkup($this->urls);
	}

	public static function FromContext() : HelpSite
	{
		return new HelpSite(Context::Paths()->GetRoot() . '/help', Context::Paths()->GetStorageRoot() . '/help');
	}

	public function Library() : HelpLibrary
	{
		return $this->library;
	}

	public function Urls() : HelpUrls
	{
		return $this->urls;
	}

	public function Markup() : HelpMarkup
	{
		return $this->markup;
	}

	public function Publication() : HelpPublication
	{
		return new HelpPublication($this->contentFolder, $this->storageFolder . '/published.txt');
	}

	public function Feedback() : HelpFeedback
	{
		return new HelpFeedback($this->storageFolder . '/feedback');
	}

	public function ReadStats() : HelpReadStats
	{
		return new HelpReadStats($this->storageFolder . '/reads');
	}

	public function CardStats() : HelpCardStats
	{
		return new HelpCardStats($this->storageFolder . '/cards');
	}

	public function Tokens() : HelpTokens
	{
		return new HelpTokens($this->storageFolder . '/tokens');
	}

	public function Page(HelpAudience $audience, \DateTimeImmutable $now) : HelpPage
	{
		return new HelpPage($this->library, $this->markup, $this->urls, $audience, $now);
	}

	public function SearchIndex() : HelpSearchIndex
	{
		return new HelpSearchIndex($this->library, $this->markup, $this->urls);
	}

	public function Statistics() : HelpStatistics
	{
		return new HelpStatistics($this->library, $this->ReadStats(), $this->Feedback(), $this->urls);
	}
}
