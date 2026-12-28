<?php

namespace helena\services\content;

use helena\classes\App;
use helena\classes\Links;
use helena\db\content\PlaceModel;
use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\db\frontend\SnapshotSearchMetrics;
use helena\services\common\BaseService;
use helena\services\content\places\PlaceTree;
use helena\services\content\places\PlaceValues;
use minga\framework\Profiling;
use minga\framework\SearchLog;
use minga\framework\Str;

/** Buscador del sitio: lugares, autores e instituciones, cifras de un lugar, indicadores, cartografías y videos. */
class ContentSearchService extends BaseService
{
	private const SCORE_EXACT = 3;
	private const SCORE_STARTS = 2;
	private const SCORE_WORDS = 1;

	private PlaceModel $placeModel;

	/** Las sugerencias que se muestran al escribir traen menos y no se registran. */
	public function Search(string $text, bool $isSuggestion) : array
	{
		Profiling::BeginTimer();
		$log = new SearchLog();
		$log->BeginSearch();
		$this->placeModel = new PlaceModel();

		$query = new SearchQuery($text, $this->LevelWords());
		$limit = 30;
		if ($isSuggestion)
			$limit = 5;

		$ret = ['Places' => [], 'People' => [], 'Figures' => [], 'Indicators' => [], 'Works' => [], 'Videos' => []];
		if (count($query->Words) > 0)
		{
			$topicWords = $this->TopicWords($query->Words);
			$places = $this->FindPlaces($query, array_values(array_diff($query->Words, $topicWords)), $limit);
			$ret['Places'] = $places;
			$ret['Figures'] = $this->Figures($places, $topicWords);
			$ret['People'] = $this->FindPeople($query->Words, $limit);
			$ret['Indicators'] = $this->FindIndicators($query->Normalized, $limit);
			$ret['Works'] = WorkCards::Build((new PublicWorkModel())->SearchByTitle($query->Words, $limit));
			$ret['Videos'] = $this->FindVideos($query->Words, $limit);
		}
		if (!$isSuggestion)
		{
			$total = 0;
			foreach ($ret as $group)
				$total += count($group);
			// El registro es común con el del visor: la marca permite distinguir el origen.
			$log->RegisterSearch('[contenidos] ' . $text, $total);
		}
		Profiling::EndTimer();
		return $ret;
	}

	private function LevelWords() : array
	{
		$words = [];
		foreach ($this->placeModel->Levels() as $level)
		{
			if (intval($level['IsCountry']) !== 1)
			{
				$words[] = $level['LevelCaption'];
				$words[] = $level['LevelCaptionPlural'];
			}
		}
		return $words;
	}

	/** Las palabras que nombran una de las cifras que se ofrecen de un lugar. */
	private function TopicWords(array $words) : array
	{
		$topicWords = [];
		foreach ($words as $word)
		{
			foreach ($this->placeModel->Categories() as $category)
			{
				if ($category['SearchCaption'] !== null && SearchQuery::Matches($word, $category['SearchCaption']))
				{
					$topicWords[] = $word;
					break;
				}
			}
		}
		return $topicWords;
	}

	private function FindPlaces(SearchQuery $query, array $words, int $limit) : array
	{
		if (count($words) === 0)
			return [];
		$country = SearchQuery::Normalize($this->CountryCaption());
		$isOnlyCountry = implode(' ', $words) === $country;
		if (!$isOnlyCountry)
			$words = array_values(array_diff($words, explode(' ', $country)));
		if (count($words) === 0)
			return [];

		$name = implode(' ', $words);
		$scored = [];
		foreach ($this->placeModel->SearchByWords($words) as $place)
		{
			if (intval($place['IsCountry']) !== 1 || $isOnlyCountry)
			{
				$caption = SearchQuery::Normalize($place['Caption']);
				$score = self::SCORE_WORDS;
				if ($caption === $name)
					$score = self::SCORE_EXACT;
				else if (str_starts_with($caption, $name))
					$score = self::SCORE_STARTS;
				$place['Score'] = $score;
				$scored[] = $place;
			}
		}
		usort($scored, function ($a, $b) {
			return [$b['Score'], $a['LevelOrder'], $b['Population']] <=> [$a['Score'], $b['LevelOrder'], $a['Population']];
		});

		$tree = new PlaceTree($this->placeModel);
		$places = [];
		foreach (array_slice($scored, 0, $limit) as $place)
		{
			$places[] = ['Id' => intval($place['Id']), 'PlaceId' => intval($place['PlaceId']), 'Caption' => $place['Caption'],
				'Description' => $tree->Describe($place, $tree->Containers($place)), 'Population' => floatval($place['Population']),
				'Score' => $place['Score']];
		}
		return $places;
	}

	/** Se toma del lugar país, porque el ajuste CountryName es opcional. */
	private function CountryCaption() : string
	{
		$countryLevelId = (new PlaceTree($this->placeModel))->CountryLevelId();
		if ($countryLevelId === null)
			return '';
		foreach ($this->placeModel->ByLevel($countryLevelId) as $country)
			return $country['Caption'];
		return '';
	}

	/** Cifras del primer lugar encontrado; si se nombra un dato, solo ese. */
	private function Figures(array $places, array $topicWords) : array
	{
		if (count($places) === 0 || (count($topicWords) === 0 && $places[0]['Score'] < self::SCORE_STARTS))
			return [];
		$place = $places[0];
		$values = new PlaceValues($this->placeModel, [$place['PlaceId']]);
		$editions = $values->ReferenceEditions();
		if (count($editions) === 0)
			return [];
		$latest = $editions[0]['Edition'];

		$figures = [];
		foreach ($values->Measures() as $measure)
		{
			$edition = $values->EditionOf($measure, $place['PlaceId'], $latest);
			if ($edition !== null)
			{
				$measureValues = $values->MeasureValues($measure, $place['PlaceId'], $edition, $latest);
				foreach ($measure['Categories'] as $position => $category)
				{
					if ($measureValues !== null && $category['SearchCaption'] !== null && $category['SearchCaption'] !== ''
						&& $this->NamesAll($topicWords, $category['SearchCaption']))
					{
						[$value, $total] = $measureValues[$position];
						$figures[] = ['PlaceId' => $place['Id'], 'PlaceCaption' => $place['Caption'], 'Label' => $category['SearchCaption'],
							'Value' => $value, 'Total' => $total, 'Kind' => $measure['Kind'], 'Unit' => $measure['Unit'],
							'Edition' => $edition, 'MeasureKey' => $measure['Key']];
					}
				}
			}
		}
		return $figures;
	}

	private function NamesAll(array $words, string $text) : bool
	{
		foreach ($words as $word)
		{
			if (!SearchQuery::Matches($word, $text))
				return false;
		}
		return true;
	}

	private function FindPeople(array $words, int $limit) : array
	{
		$model = new PublicWorkModel();
		$people = [];
		foreach ($model->PublicAuthorships() as $work)
		{
			foreach (AuthorNames::Links($work['Authors']) as $author)
			{
				if (count($people) < $limit && $this->NamesAll($words, $author['Caption']))
					$people['author/' . $author['Slug']] = ['Type' => AuthorService::TYPE_AUTHOR, 'Caption' => $author['Caption'],
						'Slug' => $author['Slug']];
			}
		}
		foreach ($model->PublicInstitutions() as $institution)
		{
			if (count($people) < $limit * 2 && $this->NamesAll($words, $institution['Caption']))
			{
				$slug = Slug::FromCaption($institution['Caption']);
				$people['institution/' . $slug] = ['Type' => AuthorService::TYPE_INSTITUTION, 'Caption' => $institution['Caption'],
					'Slug' => $slug];
			}
		}
		return array_values($people);
	}

	private function FindIndicators(string $text, int $limit) : array
	{
		$indicators = [];
		foreach ((new SnapshotSearchMetrics())->SearchMetrics($text, false, false, null) as $metric)
		{
			if (count($indicators) < $limit)
				$indicators[] = ['Id' => intval($metric['Id']), 'Caption' => $metric['Caption'],
					'Editions' => Str::Replace($metric['Extra'], "\t", ', '),
					'Url' => Links::GetWorkMetricUrl(null, intval($metric['Id']))];
		}
		return $indicators;
	}

	private function FindVideos(array $words, int $limit) : array
	{
		$videos = [];
		foreach ((new VideoModel())->Published(null, null, null, 0, 1000) as $video)
		{
			if (count($videos) < $limit && $this->NamesAll($words, $video['Caption'] . ' ' . $video['Topics']))
				$videos[] = $video;
		}
		return $videos;
	}
}
