<?php

namespace helena\services\content\slides;

/** Elige quiénes tienen turno en un día. Todas las cartografías pasan una vez antes de que una repita,
 *  en un orden que cambia en cada vuelta. */
class RoundSelector
{
	/**
	 * @param string[] $owners claves de cartografías y delimitaciones que pueden mostrarse
	 * @param string[] $shown claves que ya salieron en la vuelta actual
	 * @return array[] Owner y Round, en el orden de turno
	 */
	public static function Pick(array $owners, array $shown, int $round, int $count) : array
	{
		$picked = [];
		$pending = array_values(array_diff($owners, $shown));
		foreach (self::Shuffle($pending, $round) as $owner)
		{
			if (count($picked) < $count)
				$picked[] = ['Owner' => $owner, 'Round' => $round];
		}
		if (count($picked) === $count)
			return $picked;
		$chosen = [];
		foreach ($picked as $item)
			$chosen[] = $item['Owner'];
		foreach (self::Shuffle(array_values(array_diff($owners, $chosen)), $round + 1) as $owner)
		{
			if (count($picked) < $count)
				$picked[] = ['Owner' => $owner, 'Round' => $round + 1];
		}
		return $picked;
	}

	private static function Shuffle(array $owners, int $round) : array
	{
		usort($owners, function($first, $second) use ($round)
		{
			return strcmp(sha1($round . '|' . $first), sha1($round . '|' . $second));
		});
		return $owners;
	}

	/**
	 * Alterna preguntas con las demás y evita, si hay alternativa, dos seguidas del mismo tema.
	 * @param array[] $slides con Type y TopicId
	 */
	public static function Interleave(array $slides) : array
	{
		$questions = [];
		$others = [];
		foreach ($slides as $slide)
		{
			if ($slide['Type'] === SlideRecipe::TYPE_QUESTION)
				$questions[] = $slide;
			else
				$others[] = $slide;
		}
		$pending = [$questions, $others];
		$ordered = [];
		while (count($pending[0]) + count($pending[1]) > 0)
		{
			$group = count($ordered) % 2;
			if (count($pending[$group]) === 0)
				$group = 1 - $group;
			$position = self::FirstOfOtherTopic($pending[$group], $ordered);
			$taken = array_splice($pending[$group], $position, 1);
			$ordered[] = $taken[0];
		}
		return $ordered;
	}

	private static function FirstOfOtherTopic(array $group, array $ordered) : int
	{
		if (count($ordered) === 0)
			return 0;
		$previousTopic = $ordered[count($ordered) - 1]['TopicId'];
		foreach ($group as $position => $slide)
		{
			if ($slide['TopicId'] !== $previousTopic)
				return $position;
		}
		return 0;
	}
}
