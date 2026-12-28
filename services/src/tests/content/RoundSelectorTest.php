<?php

namespace helena\tests\content;

use helena\services\content\slides\RoundSelector;
use PHPUnit\Framework\TestCase;

class RoundSelectorTest extends TestCase
{
	public function testEnUnaVueltaCompletaTodasSalenUnaVez() : void
	{
		$owners = ['w1', 'w2', 'w3', 'w4', 'w5'];
		$shown = [];
		$firstRound = [];
		for ($day = 0; $day < 3; $day++)
		{
			foreach (RoundSelector::Pick($owners, $shown, 1, 2) as $item)
			{
				if ($item['Round'] === 1)
				{
					$firstRound[] = $item['Owner'];
					$shown[] = $item['Owner'];
				}
			}
		}
		sort($firstRound);
		$this->assertSame($owners, $firstRound);
	}

	public function testUnDiaNoRepiteCartografia() : void
	{
		$picked = RoundSelector::Pick(['w1', 'w2', 'w3'], ['w1', 'w2'], 4, 3);

		$names = [];
		foreach ($picked as $item)
			$names[] = $item['Owner'];
		$this->assertCount(3, array_unique($names));
		$this->assertSame('w3', $names[0]);
		$this->assertSame(5, $picked[1]['Round']);
	}

	public function testAlternaPreguntasConAfirmaciones() : void
	{
		$slides = [['Type' => 'question', 'TopicId' => 1], ['Type' => 'question', 'TopicId' => 2],
			['Type' => 'share', 'TopicId' => 1], ['Type' => 'amount', 'TopicId' => 2]];

		$ordered = RoundSelector::Interleave($slides);

		$this->assertSame(['question', 'amount', 'question', 'share'],
			[$ordered[0]['Type'], $ordered[1]['Type'], $ordered[2]['Type'], $ordered[3]['Type']]);
	}
}
