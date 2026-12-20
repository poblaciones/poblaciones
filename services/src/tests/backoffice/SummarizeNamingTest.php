<?php

namespace helena\tests\backoffice;

use PHPUnit\Framework\TestCase;
use helena\services\backoffice\summarize\SummarizeNaming;

class SummarizeNamingTest extends TestCase
{
	public function testSingularOfCommonGeographies()
	{
		$this->assertSame('departamento', SummarizeNaming::Singular('Departamentos'));
		$this->assertSame('provincia', SummarizeNaming::Singular('Provincias'));
		$this->assertSame('región', SummarizeNaming::Singular('Regiones'));
		$this->assertSame('partido', SummarizeNaming::Singular('Partidos'));
		$this->assertSame('municipio', SummarizeNaming::Singular('Municipios'));
		$this->assertSame('radio censal', SummarizeNaming::Singular('Radios censales'));
	}

	public function testSingularKeepsWordsAfterConnector()
	{
		$this->assertSame('división de gobiernos locales', SummarizeNaming::Singular('Divisiones de gobiernos locales'));
	}

	public function testSingularKeepsAcronyms()
	{
		$this->assertSame('CABA', SummarizeNaming::Singular('CABA'));
	}

	public function testBuildNameAppendsLevel()
	{
		$this->assertSame('Escuelas por departamento', SummarizeNaming::BuildName('Escuelas', null, 'Departamentos'));
	}

	public function testBuildNameReplacesCurrentLevelSuffix()
	{
		$this->assertSame('Escuelas por provincia', SummarizeNaming::BuildName('Escuelas por departamento', 'Departamentos', 'Provincias'));
		$this->assertSame('Escuelas por provincia', SummarizeNaming::BuildName('Escuelas, departamento', 'Departamentos', 'Provincias'));
	}

	public function testBuildNameKeepsUnrelatedSuffix()
	{
		$this->assertSame('Escuelas por sector por provincia', SummarizeNaming::BuildName('Escuelas por sector', 'Departamentos', 'Provincias'));
	}

	public function testBuildNameIsLimitedInLength()
	{
		$name = SummarizeNaming::BuildName(str_repeat('a', 150), null, 'Departamentos');
		$this->assertLessThanOrEqual(SummarizeNaming::MAX_CAPTION_LENGTH - SummarizeNaming::DUPLICATE_SUFFIX_RESERVE, mb_strlen($name));
		$this->assertStringEndsWith(' por departamento', $name);
	}

	public function testStripLevelSuffixKeepsNameWhenNothingRemains()
	{
		$this->assertSame('por departamento', SummarizeNaming::StripLevelSuffix('por departamento', 'Departamentos'));
	}
}
