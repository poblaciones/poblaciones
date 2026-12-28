<?php

namespace helena\services\studio;

use helena\db\content\UsageNamesModel;
use helena\services\content\ContentStatistics;

/** Resume el registro de sucesos de un mes para las tablas de studio. */
class UsageSummary
{
	public function __construct(private ?string $month, private int $maxRows)
	{
	}

	public function Sections() : array
	{
		return [
			'Pages' => $this->Pages(),
			'PageTypes' => $this->PageTypes(),
			'Videographies' => $this->Videographies(),
			'Places' => $this->Places(),
			'Years' => $this->Years(),
			'Slides' => $this->Slides(),
			'Searches' => $this->Searches(false),
			'EmptySearches' => $this->Searches(true),
			'MapOpenings' => $this->MapOpenings(),
		];
	}

	private function Events(string $type) : array
	{
		if ($this->month === null)
			return [];
		return ContentStatistics::Read($this->month, $type);
	}

	private function Count(array $events, array $fields) : array
	{
		$rows = [];
		foreach ($events as $event)
		{
			$values = [];
			foreach ($fields as $field)
				$values[$field] = $event[$field];
			$key = implode("\t", $values);
			if (!array_key_exists($key, $rows))
				$rows[$key] = $values + ['Times' => 0];
			$rows[$key]['Times']++;
		}
		return $this->Top(array_values($rows), 'Times');
	}

	private function Top(array $rows, string $orderBy) : array
	{
		usort($rows, function (array $one, array $other) use ($orderBy) {
			return $other[$orderBy] <=> $one[$orderBy];
		});
		return array_slice($rows, 0, $this->maxRows);
	}

	private function Pages() : array
	{
		return $this->Count($this->Events('page'), ['path']);
	}

	private function PageTypes() : array
	{
		return $this->Count($this->Events('page'), ['page']);
	}

	private function Videographies() : array
	{
		$names = new UsageNamesModel();
		$rows = [];
		foreach ($this->Events('videography') as $event)
		{
			$key = $event['place'] . "\t" . $event['topic'];
			if (!array_key_exists($key, $rows))
				$rows[$key] = ['place' => $event['place'], 'topic' => $event['topic'], 'Plays' => 0, 'Halves' => 0, 'Ends' => 0];
			if ($event['event'] === 'play')
				$rows[$key]['Plays']++;
			else if ($event['event'] === 'half')
				$rows[$key]['Halves']++;
			else if ($event['event'] === 'end')
				$rows[$key]['Ends']++;
		}
		$rows = $this->Top(array_values($rows), 'Plays');
		foreach ($rows as &$row)
			$row['Place'] = $names->Place(intval($row['place']));
		return $rows;
	}

	private function Places() : array
	{
		$names = new UsageNamesModel();
		$rows = $this->Count($this->Events('place'), ['id']);
		foreach ($rows as &$row)
			$row['Place'] = $names->Place(intval($row['id']));
		return $rows;
	}

	private function Years() : array
	{
		return $this->Count($this->Events('place'), ['edition']);
	}

	private function Slides() : array
	{
		$names = new UsageNamesModel();
		$rows = [];
		foreach (['slideShown' => 'Shown', 'slideClick' => 'Clicks'] as $type => $column)
		{
			foreach ($this->Events($type) as $event)
			{
				$id = intval($event['id']);
				if (!array_key_exists($id, $rows))
					$rows[$id] = ['id' => $id, 'Shown' => 0, 'Clicks' => 0];
				$rows[$id][$column]++;
			}
		}
		$rows = $this->Top(array_values($rows), 'Shown');
		foreach ($rows as &$row)
			$row['Text'] = $names->Slide($row['id']);
		return $rows;
	}

	private function Searches(bool $onlyEmpty) : array
	{
		$events = [];
		foreach ($this->Events('search') as $event)
		{
			if (!$onlyEmpty || intval($event['found']) === 0)
			{
				$event['q'] = mb_strtolower($event['q']);
				$events[] = $event;
			}
		}
		return $this->Count($events, ['q', 'origin']);
	}

	private function MapOpenings() : array
	{
		return $this->Count($this->Events('map'), ['from']);
	}
}
