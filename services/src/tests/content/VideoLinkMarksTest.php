<?php

namespace helena\tests\content;

use helena\services\content\VideoLinkMarks;
use PHPUnit\Framework\TestCase;

class VideoLinkMarksTest extends TestCase
{
	private const TEXT = "Uno {enlace_video}\n\nCompleto: {enlace_video_largo}\n\nFin";

	public function testReemplazaLasDosDirecciones() : void
	{
		$this->assertSame("Uno A\n\nCompleto: B\n\nFin", VideoLinkMarks::Replace(self::TEXT, 'A', 'B'));
	}

	public function testSinVideoLargoPublicadoOmiteElRenglon() : void
	{
		$this->assertSame("Uno A\n\nFin", VideoLinkMarks::Replace(self::TEXT, 'A', null));
	}

	public function testUnTextoSinMarcasNoCambia() : void
	{
		$this->assertSame("Uno\n\n\n\nDos ", VideoLinkMarks::Replace("Uno\n\n\n\nDos ", 'A', null));
	}
}
