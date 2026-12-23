<?php

namespace helena\classes\help;

/**
 * Lo que la administración ve del uso de la ayuda: lecturas, valoraciones y comentarios del último año.
 */
final class HelpStatistics
{
	private HelpLibrary $library;
	private HelpReadStats $reads;
	private HelpFeedback $feedback;
	private HelpUrls $urls;

	public function __construct(HelpLibrary $library, HelpReadStats $reads, HelpFeedback $feedback, HelpUrls $urls)
	{
		$this->library = $library;
		$this->reads = $reads;
		$this->feedback = $feedback;
		$this->urls = $urls;
	}

	/** @return array{pages: array<int, array>, comments: array<int, array>} Las páginas, de la más leída a la menos leída. Incluye las que no tuvieron lecturas. */
	public function Report(\DateTimeImmutable $now) : array
	{
		$since = $now->modify('-1 year');
		$reads = $this->reads->Totals($now);
		$ratings = $this->feedback->Totals($since);
		$pages = [];
		foreach ($this->library->Pages() as $node)
		{
			$pages[] = $this->Row($node, $reads, $ratings);
		}
		usort($pages, function(array $first, array $second) : int {
			if ($first['reads'] == $second['reads'])
				return strcmp($first['path'], $second['path']);
			return $second['reads'] - $first['reads'];
		});

		$comments = [];
		foreach ($this->feedback->NegativeComments($since) as $comment)
		{
			$comment['url'] = $this->urls->Page($comment['path']);
			$comments[] = $comment;
		}
		return ['pages' => $pages, 'comments' => $comments];
	}

	private function Row(HelpNode $node, array $reads, array $ratings) : array
	{
		$path = $node->Path();
		$row = [
			'path' => $path,
			'url' => $this->urls->Page($path),
			'title' => $this->library->Document($node)->Title(),
			'module' => $this->library->Document($this->library->Module($node))->Title(),
			'reads' => 0, 'useful' => 0, 'notUseful' => 0,
		];
		if (isset($reads[$path]))
			$row['reads'] = $reads[$path];
		if (isset($ratings[$path]))
		{
			$row['useful'] = $ratings[$path]['useful'];
			$row['notUseful'] = $ratings[$path]['notUseful'];
		}
		return $row;
	}
}
