<?php

namespace helena\classes\help;

use minga\framework\Str;

/** Markdown restringido a HTML. Escapa todo el texto; la sintaxis está en `help/pautas_ayuda.md`. */
final class HelpMarkup
{
	private HelpUrls $urls;

	public function __construct(HelpUrls $urls)
	{
		$this->urls = $urls;
	}

	private const Plain = 'plain';
	private const Presentation = 'presentation';
	private const PresentationOpening = 'opening';

	public function ToHtml(string $markdown) : string
	{
		return $this->Render($markdown, self::Plain);
	}

	/** En la presentación de un módulo, las listas se muestran como tarjetas o como pasos. */
	public function PresentationHtml(string $markdown) : string
	{
		return $this->Render($markdown, self::Presentation);
	}

	/**
	 * El comienzo de la presentación de un módulo: como `PresentationHtml`, con el primer párrafo destacado.
	 */
	public function PresentationOpeningHtml(string $markdown) : string
	{
		return $this->Render($markdown, self::PresentationOpening);
	}

	private function Render(string $markdown, string $style) : string
	{
		$html = '';
		foreach ($this->Segments(explode("\n", $markdown)) as $segment)
		{
			$segmentStyle = $style;
			if ($html != '' && $style == self::PresentationOpening)
				$segmentStyle = self::Presentation;
			if ($segment['isTable'])
				$html .= $this->TableHtml($segment['lines']);
			else
				$html .= $this->TextHtml($segment['lines'], $segmentStyle);
		}
		return $html;
	}

	/** @param string[] $lines
	 * @return array<int, array{isTable: bool, lines: string[]}> */
	private function Segments(array $lines) : array
	{
		$segments = [];
		$text = [];
		$index = 0;
		while ($index < count($lines))
		{
			if ($this->StartsTable($lines, $index))
			{
				if (count($text) > 0)
					$segments[] = ['isTable' => false, 'lines' => $text];
				$text = [];
				$table = [$lines[$index], $lines[$index + 1]];
				$index += 2;
				while ($index < count($lines) && Str::StartsWith(trim($lines[$index]), '|'))
				{
					$table[] = $lines[$index];
					$index++;
				}
				$segments[] = ['isTable' => true, 'lines' => $table];
			}
			else
			{
				$text[] = $lines[$index];
				$index++;
			}
		}
		if (count($text) > 0)
			$segments[] = ['isTable' => false, 'lines' => $text];
		return $segments;
	}

	/**
	 * @param string[] $lines
	 */
	private function StartsTable(array $lines, int $index) : bool
	{
		if ($index + 1 >= count($lines) || Str::StartsWith(trim($lines[$index]), '|') == false)
			return false;
		return preg_match('/^\|\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?$/', trim($lines[$index + 1])) === 1;
	}

	/**
	 * @param string[] $lines El encabezado, la línea separadora y las filas.
	 */
	private function TableHtml(array $lines) : string
	{
		$html = '<div class="ay-tabla-caja"><table class="table ay-tabla"><thead><tr>';
		foreach ($this->Cells($lines[0]) as $cell)
			$html .= '<th scope="col">' . $this->Inline($cell) . '</th>';
		$html .= '</tr></thead><tbody>';
		foreach (array_slice($lines, 2) as $row)
		{
			$html .= '<tr>';
			foreach ($this->Cells($row) as $cell)
				$html .= '<td>' . $this->Inline($cell) . '</td>';
			$html .= '</tr>';
		}
		return $html . '</tbody></table></div>';
	}

	/**
	 * @return string[] Las celdas de una fila; «\|» escribe una barra dentro de una celda.
	 */
	private function Cells(string $line) : array
	{
		$content = trim($line);
		$content = substr($content, 1);
		if (Str::EndsWith($content, '|') && Str::EndsWith($content, '\\|') == false)
			$content = substr($content, 0, -1);
		$cells = [];
		foreach (preg_split('/(?<!\\\\)\|/', $content) as $cell)
			$cells[] = trim(str_replace('\\|', '|', $cell));
		return $cells;
	}

	/**
	 * @param string[] $lines
	 */
	private function TextHtml(array $lines, string $style) : string
	{
		$html = '';
		$paragraph = [];
		$list = null;
		foreach ($lines as $raw)
		{
			$line = trim($raw);
			if ($line == '' || Str::StartsWith($line, '#') || $this->ListItem($line) !== null)
			{
				$html .= $this->Paragraph($paragraph, $style == self::PresentationOpening && $html == '');
				$paragraph = [];
			}
			$item = $this->ListItem($line);
			if ($list !== null && ($item === null || $list['tag'] != $item['tag']))
			{
				$html .= $this->ListHtml($list, $style);
				$list = null;
			}
			if ($item !== null)
			{
				if ($list === null)
					$list = ['tag' => $item['tag'], 'start' => $item['number'], 'items' => []];
				$list['items'][] = $item['text'];
			}
			else if (Str::StartsWith($line, '## '))
				$html .= '<h2 id="' . $this->Slug(substr($line, 3)) . '">' . $this->Inline(substr($line, 3)) . '</h2>';
			else if (Str::StartsWith($line, '### '))
				$html .= '<h3>' . $this->Inline(substr($line, 4)) . '</h3>';
			else if ($line != '')
				$paragraph[] = $line;
		}
		$html .= $this->Paragraph($paragraph, $style == self::PresentationOpening && $html == '');
		if ($list !== null)
			$html .= $this->ListHtml($list, $style);
		return $html;
	}

	public function Inline(string $text) : string
	{
		$html = '';
		$parts = preg_split('/(`[^`]+`)/', $text, -1, PREG_SPLIT_DELIM_CAPTURE);
		foreach ($parts as $part)
		{
			if (preg_match('/^`([^`]+)`$/', $part, $match) === 1)
				$html .= '<code>' . htmlspecialchars($match[1], ENT_QUOTES) . '</code>';
			else
				$html .= $this->Formatted($part);
		}
		return $html;
	}

	private function Formatted(string $text) : string
	{
		$html = htmlspecialchars($text, ENT_QUOTES);
		$html = preg_replace('/\*\*([^*]+)\*\*/', '<strong>$1</strong>', $html);
		$html = preg_replace('/\*([^*]+)\*/', '<em>$1</em>', $html);
		return preg_replace_callback('/\[([^\]]+)\]\(([^)\s]+)\)/', function(array $match) : string {
			return $this->Link($match[1], htmlspecialchars_decode($match[2], ENT_QUOTES));
		}, $html);
	}

	/**
	 * El texto sin marcas, para el buscador y el índice del sitio.
	 */
	public function PlainText(string $markdown) : string
	{
		$text = preg_replace('/^\s*\|[\s|:-]*$/m', '', $markdown);
		$text = preg_replace_callback('/^\s*\|.*$/m', function(array $match) : string {
			return str_replace('|', ' ', $match[0]);
		}, $text);
		$text = preg_replace('/^#+ |^- |^\d+\. /m', '', $text);
		$text = preg_replace('/\[([^\]]+)\]\([^)]*\)/', '$1', $text);
		$text = str_replace(['**', '*', '`'], '', $text);
		return trim(preg_replace('/\s+/u', ' ', $text));
	}

	/**
	 * El identificador de un subtítulo, que es también el ancla de su sección: sin tildes, en minúsculas y con guiones.
	 */
	public function Slug(string $text) : string
	{
		return (new HelpSlug())->FromText($this->PlainText($text));
	}

	/** @return array<int, array{id: string, title: string, text: string}> Subtítulos «## »; el título, en HTML. */
	public function Sections(HelpDocument $document) : array
	{
		$sections = [];
		foreach ($document->Blocks() as $block)
		{
			if ($block->IsText())
			{
				foreach (explode("\n", $block->Markdown()) as $line)
				{
					if (Str::StartsWith($line, '## '))
						$sections[] = ['id' => $this->Slug(substr($line, 3)), 'title' => $this->Inline(substr($line, 3)), 'text' => $this->PlainText(substr($line, 3))];
				}
			}
		}
		return $sections;
	}

	/**
	 * @return array{tag: string, text: string}|null
	 */
	private function ListItem(string $line) : ?array
	{
		if (Str::StartsWith($line, '- '))
			return ['tag' => 'ul', 'number' => 1, 'text' => substr($line, 2)];
		if (preg_match('/^(\d+)\. (.*)$/', $line, $match) === 1)
			return ['tag' => 'ol', 'number' => (int) $match[1], 'text' => $match[2]];
		return null;
	}

	/**
	 * @param string[] $lines
	 */
	private function Paragraph(array $lines, bool $isOpening) : string
	{
		if (count($lines) == 0)
			return '';
		$open = '<p>';
		if ($isOpening)
			$open = '<p class="ay-ayuda-bajada">';
		return $open . $this->Inline(implode(' ', $lines)) . '</p>';
	}

	private function ListHtml(array $list, string $style) : string
	{
		$class = $this->ListClass($list, $style);
		$html = '<' . $list['tag'] . $class;
		// Una imagen entre dos pasos corta la lista: la que sigue retoma la numeración escrita.
		if ($list['start'] != 1)
			$html .= ' start="' . $list['start'] . '"';
		$html .= '>';
		foreach ($list['items'] as $item)
		{
			if ($class == ' class="ay-ayuda-ofrece"')
				$item = self::WithoutTitleSeparator($item);
			$html .= '<li>' . $this->Inline($item) . '</li>';
		}
		return $html . '</' . $list['tag'] . '>';
	}

	/**
	 * En un bloque el título y la frase van en renglones distintos: «**Título**: frase» pasa a «**Título** Frase».
	 */
	private static function WithoutTitleSeparator(string $item) : string
	{
		if (preg_match('/^(\*\*[^*]+\*\*): (\S)(.*)$/su', $item, $match) !== 1)
			return $item;
		return $match[1] . ' ' . mb_strtoupper($match[2]) . $match[3];
	}

	private function ListClass(array $list, string $style) : string
	{
		if ($style == self::Plain)
			return '';
		if ($list['tag'] == 'ol')
			return ' class="ay-ayuda-pasos"';
		foreach ($list['items'] as $item)
		{
			if (Str::StartsWith($item, '**') == false)
				return '';
		}
		return ' class="ay-ayuda-ofrece"';
	}

	private function Link(string $label, string $url) : string
	{
		if (Str::StartsWith($url, 'help:'))
		{
			$parts = explode('#', substr($url, 5), 2);
			$href = $this->urls->Page($parts[0]);
			if (count($parts) == 2)
				$href .= '#' . $parts[1];
			return '<a href="' . htmlspecialchars($href, ENT_QUOTES) . '">' . $label . '</a>';
		}
		if (Str::StartsWith($url, 'goto:'))
		{
			return '<a href="' . htmlspecialchars($this->urls->Goto(substr($url, 5)), ENT_QUOTES) . '" target="_blank" rel="noopener">' . $label
				. ' <i class="fas fa-external-link-alt" aria-hidden="true"></i><span class="visually-hidden"> (se abre en una pestaña nueva)</span></a>';
		}
		if (Str::StartsWith($url, 'https://') || Str::StartsWith($url, 'http://'))
			return '<a href="' . htmlspecialchars($url, ENT_QUOTES) . '" target="_blank" rel="noopener">' . $label . '</a>';
		if (Str::StartsWith($url, 'mailto:'))
			return '<a href="' . htmlspecialchars($url, ENT_QUOTES) . '">' . $label . '</a>';
		return $label;
	}
}
