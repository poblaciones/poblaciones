<?php

namespace helena\tests\content;

use PHPUnit\Framework\TestCase;

/**
 * El sitio tiene que servir para otro país: ningún nombre, nivel, relevamiento ni año puede estar escrito en el código.
 */
class GeneralityTest extends TestCase
{
	private const FORBIDDEN = '/\b(argentina|provincias?|municipios?|censos?|indec|caba|18[5-9]\d|19\d\d|20\d\d|2100)\b/i';

	private const SOURCES = [
		'services/content/*.php',
		'services/content/slides/*.php',
		'classes/settings/ContentSettings.php',
		'controllers/frontend/cContent.php',
		'controllers/frontend/cRemoteContent.php',
		'controllers/admins/cStudio.php'
	];

	public function testElCodigoDeContenidosNoNombraAlPais() : void
	{
		$found = [];
		foreach (self::SOURCES as $pattern)
		{
			$files = glob(__DIR__ . '/../../' . $pattern);
			$this->assertNotEmpty($files, 'No se encontraron fuentes en ' . $pattern);
			foreach ($files as $file)
			{
				if (preg_match(self::FORBIDDEN, self::GetCodeWithoutComments($file), $matches) === 1)
					$found[] = basename($file) . ': ' . $matches[0];
			}
		}
		$this->assertSame([], $found);
	}

	private static function GetCodeWithoutComments(string $file) : string
	{
		$code = '';
		foreach (token_get_all(file_get_contents($file)) as $token)
		{
			if (is_array($token))
			{
				if ($token[0] !== T_COMMENT && $token[0] !== T_DOC_COMMENT)
					$code .= $token[1];
			}
			else
				$code .= $token;
		}
		return $code;
	}
}
