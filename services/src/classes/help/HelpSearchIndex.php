<?php

namespace helena\classes\help;

use minga\framework\Str;

/** Índice del buscador en el navegador. Excluye las capturas: su resumen describe la imagen. */
final class HelpSearchIndex
{
	private HelpLibrary $library;
	private HelpMarkup $markup;
	private HelpUrls $urls;

	public function __construct(HelpLibrary $library, HelpMarkup $markup, HelpUrls $urls)
	{
		$this->library = $library;
		$this->markup = $markup;
		$this->urls = $urls;
	}

	/**
	 * @return array<int, array{url: string, title: string, route: string, summary: string, keywords: string, draft: bool, sections: array}>
	 */
	public function Entries(HelpAudience $audience) : array
	{
		$entries = [];
		foreach ($this->library->Pages() as $node)
		{
			if ($this->library->IsVisible($node, $audience))
				$entries[] = $this->Entry($node);
		}
		return $entries;
	}

	private function Entry(HelpNode $node) : array
	{
		$document = $this->library->Document($node);
		$route = [];
		foreach ($this->library->Ancestors($node) as $ancestor)
			$route[] = $this->library->Document($ancestor)->Title();
		return [
			'url' => $this->urls->Page($node->Path()),
			'title' => $document->Title(),
			'route' => implode(' › ', $route),
			'summary' => $document->Summary(),
			'keywords' => $document->Keywords(),
			'draft' => $document->IsDraft(),
			'sections' => $this->Sections($document),
		];
	}

	/** @return array<int, array{id: string, title: string, text: string}> La primera sección no tiene ancla. */
	public function Sections(HelpDocument $document) : array
	{
		$sections = [['id' => '', 'title' => '', 'text' => '']];
		foreach ($document->Blocks() as $block)
		{
			if ($block->IsImage() == false)
			{
				foreach (explode("\n", $block->Markdown()) as $line)
				{
					$last = count($sections) - 1;
					if (Str::StartsWith($line, '## '))
						$sections[] = ['id' => $this->markup->Slug(substr($line, 3)), 'title' => $this->markup->PlainText(substr($line, 3)), 'text' => ''];
					else
						$sections[$last]['text'] = trim($sections[$last]['text'] . ' ' . $this->markup->PlainText($line));
				}
			}
		}
		return $sections;
	}
}
