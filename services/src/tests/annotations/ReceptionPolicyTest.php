<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\ReceptionPolicy;
use minga\framework\PublicException;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la política de recepción de comentarios de una cartografía. No requieren base de datos.
 */
class ReceptionPolicyTest extends TestCase
{
	public function testRejectsViewsAsReceivableType() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('La recepción no admite elementos de este tipo.');
		new ReceptionPolicy(true, ['COMMENT', 'VIEW'], false);
	}

	public function testDisabledPolicyIsOffWithDefaultTypesAndNoNotification() : void
	{
		$policy = ReceptionPolicy::Disabled();
		$this->assertFalse($policy->Enabled());
		$this->assertSame(['MARKER', 'COMMENT'], $policy->Types());
		$this->assertFalse($policy->NotifyByEmail());
	}

	public function testDisabledPolicyAllowsNothing() : void
	{
		$this->assertFalse(ReceptionPolicy::Disabled()->AllowsType('MARKER'));
	}

	public function testEnabledPolicyAllowsOnlyItsTypes() : void
	{
		$policy = new ReceptionPolicy(true, ['COMMENT', 'MARKER'], false);
		$this->assertTrue($policy->AllowsType('MARKER'));
		$this->assertTrue($policy->AllowsType('COMMENT'));
		$this->assertFalse($policy->AllowsType('POLYGON'));
	}

	public function testTypesAreKeptInCanonicalOrder() : void
	{
		$policy = new ReceptionPolicy(true, ['COMMENT', 'LINE', 'MARKER'], false);
		$this->assertSame(['MARKER', 'LINE', 'COMMENT'], $policy->Types());
	}

	public function testFromClientReadsAllFields() : void
	{
		$policy = ReceptionPolicy::FromClient(['Enabled' => true, 'Types' => ['MARKER'], 'NotifyByEmail' => true]);
		$this->assertSame(['Enabled' => true, 'Types' => ['MARKER'], 'NotifyByEmail' => true], $policy->ToArray());
	}

	public function testFromClientRejectsMissingFlags() : void
	{
		$this->expectException(PublicException::class);
		ReceptionPolicy::FromClient(['Enabled' => true, 'Types' => ['MARKER']]);
	}

	public function testFromClientRejectsNonBooleanFlags() : void
	{
		$this->expectException(PublicException::class);
		ReceptionPolicy::FromClient(['Enabled' => 1, 'Types' => ['MARKER'], 'NotifyByEmail' => false]);
	}

	public function testFromClientRejectsMissingTypes() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Deben indicarse los tipos habilitados.');
		ReceptionPolicy::FromClient(['Enabled' => false, 'NotifyByEmail' => false]);
	}

	public function testFromClientRejectsEnablingWithoutTypes() : void
	{
		$this->expectException(PublicException::class);
		$this->expectExceptionMessage('Para habilitar la recepción debe haber al menos un tipo habilitado.');
		ReceptionPolicy::FromClient(['Enabled' => true, 'Types' => [], 'NotifyByEmail' => false]);
	}

	public function testFromClientAcceptsDisablingWithoutTypes() : void
	{
		$policy = ReceptionPolicy::FromClient(['Enabled' => false, 'Types' => [], 'NotifyByEmail' => false]);
		$this->assertFalse($policy->Enabled());
	}

	public function testFromClientRejectsNonArrays() : void
	{
		$this->expectException(PublicException::class);
		ReceptionPolicy::FromClient('x');
	}
}
