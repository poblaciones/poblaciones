<?php

namespace helena\tests\content;

use helena\services\content\ContentHtml;
use PHPUnit\Framework\TestCase;

class ContentHtmlTest extends TestCase
{
	public function testConservaElFormatoYQuitaLoPeligroso() : void
	{
		$html = '<h2>Título</h2><p onclick="x()">Texto <strong>destacado</strong></p><script>alert(1)</script>';

		$clean = ContentHtml::Sanitize($html);

		$this->assertSame('<h2>Título</h2><p>Texto <strong>destacado</strong></p>', $clean);
	}

	public function testQuitaLasImagenesDeOtrosSitios() : void
	{
		$clean = ContentHtml::Sanitize('<p><img src="https://otro.example/a.png" alt="a" /></p>');

		$this->assertSame('<p></p>', $clean);
	}
}
