<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\PermissionsDiff;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la diferencia entre personas con acceso actuales y pedidas. No requieren base de datos.
 */
class PermissionsDiffTest extends TestCase
{
	public function testSamePermissionsProduceEmptyDiff() : void
	{
		$permissions = ['ana@x.org' => 'E', 'beto@x.org' => 'V'];
		$this->assertTrue(PermissionsDiff::Compute($permissions, $permissions)->IsEmpty());
	}

	public function testNewPersonIsAdded() : void
	{
		$diff = PermissionsDiff::Compute([], ['ana@x.org' => 'E']);
		$this->assertSame(['ana@x.org' => 'E'], $diff->Add);
		$this->assertSame([], $diff->Change);
		$this->assertSame([], $diff->Remove);
		$this->assertFalse($diff->IsEmpty());
	}

	public function testDifferentRoleIsAChange() : void
	{
		$diff = PermissionsDiff::Compute(['ana@x.org' => 'V'], ['ana@x.org' => 'A']);
		$this->assertSame(['ana@x.org' => 'A'], $diff->Change);
		$this->assertSame([], $diff->Add);
	}

	public function testMissingPersonIsRemoved() : void
	{
		$diff = PermissionsDiff::Compute(['ana@x.org' => 'V', 'beto@x.org' => 'E'], ['beto@x.org' => 'E']);
		$this->assertSame(['ana@x.org'], $diff->Remove);
	}

	public function testMixedChangesAreSeparated() : void
	{
		$current = ['ana@x.org' => 'V', 'beto@x.org' => 'E', 'carla@x.org' => 'A'];
		$desired = ['ana@x.org' => 'E', 'carla@x.org' => 'A', 'dora@x.org' => 'V'];
		$diff = PermissionsDiff::Compute($current, $desired);
		$this->assertSame(['dora@x.org' => 'V'], $diff->Add);
		$this->assertSame(['ana@x.org' => 'E'], $diff->Change);
		$this->assertSame(['beto@x.org'], $diff->Remove);
	}
}
