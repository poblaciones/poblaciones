<?php declare(strict_types=1);

namespace helena\tests\annotations;

use helena\classes\annotations\MembersDiff;
use PHPUnit\Framework\TestCase;

/**
 * Pruebas de la diferencia entre personas con acceso actuales y pedidas. No requieren base de datos.
 */
class MembersDiffTest extends TestCase
{
	public function testSameMembersProduceEmptyDiff() : void
	{
		$members = ['ana@x.org' => 'E', 'beto@x.org' => 'V'];
		$this->assertTrue(MembersDiff::Compute($members, $members)->IsEmpty());
	}

	public function testNewPersonIsAdded() : void
	{
		$diff = MembersDiff::Compute([], ['ana@x.org' => 'E']);
		$this->assertSame(['ana@x.org' => 'E'], $diff->Add);
		$this->assertSame([], $diff->Change);
		$this->assertSame([], $diff->Remove);
		$this->assertFalse($diff->IsEmpty());
	}

	public function testDifferentRoleIsAChange() : void
	{
		$diff = MembersDiff::Compute(['ana@x.org' => 'V'], ['ana@x.org' => 'A']);
		$this->assertSame(['ana@x.org' => 'A'], $diff->Change);
		$this->assertSame([], $diff->Add);
	}

	public function testMissingPersonIsRemoved() : void
	{
		$diff = MembersDiff::Compute(['ana@x.org' => 'V', 'beto@x.org' => 'E'], ['beto@x.org' => 'E']);
		$this->assertSame(['ana@x.org'], $diff->Remove);
	}

	public function testMixedChangesAreSeparated() : void
	{
		$current = ['ana@x.org' => 'V', 'beto@x.org' => 'E', 'carla@x.org' => 'A'];
		$desired = ['ana@x.org' => 'E', 'carla@x.org' => 'A', 'dora@x.org' => 'V'];
		$diff = MembersDiff::Compute($current, $desired);
		$this->assertSame(['dora@x.org' => 'V'], $diff->Add);
		$this->assertSame(['ana@x.org' => 'E'], $diff->Change);
		$this->assertSame(['beto@x.org'], $diff->Remove);
	}
}
