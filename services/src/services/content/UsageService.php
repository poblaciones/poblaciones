<?php

namespace helena\services\content;

use helena\classes\Session;
use helena\db\content\UsageModel;
use helena\db\content\VideoModel;
use helena\services\common\BaseService;
use minga\framework\PublicException;

class UsageService extends BaseService
{
	public const EVENT_PLAY = 'play';
	public const EVENT_HALF = 'half';
	public const EVENT_END = 'end';
	// Fracción del archivo que se descargó sin haberse contado todavía.
	public const EVENT_BYTES = 'bytes';

	private const MAX_EVENTS = 100;
	private const MAX_TEXT_LENGTH = 120;
	// Datos que se guardan de cada tipo de suceso. Lo que no figura se descarta.
	private const FIELDS = [
		'page' => ['page', 'path'],
		'place' => ['id', 'edition'],
		'slideShown' => ['id'],
		'slideClick' => ['id'],
		'search' => ['q', 'found', 'origin'],
		'map' => ['from'],
		'videography' => ['place', 'topic', 'event'],
	];

	public function RegisterEvents(string $eventsJson) : string
	{
		if (Session::IsMegaUser())
			return self::OK;
		$events = json_decode($eventsJson, true);
		if (!is_array($events) || count($events) > self::MAX_EVENTS)
			throw new PublicException('La lista de sucesos no es válida.');
		foreach ($events as $event)
		{
			$type = self::TypeOf($event);
			ContentStatistics::Append($type, self::Clean($type, $event));
		}
		return self::OK;
	}

	private static function TypeOf(mixed $event) : string
	{
		if (!is_array($event) || !isset($event['t']) || !is_string($event['t']) || !array_key_exists($event['t'], self::FIELDS))
			throw new PublicException('Suceso desconocido.');
		return $event['t'];
	}

	public static function Clean(string $type, array $event) : array
	{
		$ret = [];
		foreach (self::FIELDS[$type] as $field)
		{
			$value = '';
			if (isset($event[$field]) && is_scalar($event[$field]))
				$value = mb_substr(trim((string) $event[$field]), 0, self::MAX_TEXT_LENGTH);
			$ret[$field] = $value;
		}
		return $ret;
	}

	public function RegisterVideoUse(int $videoId, string $event, float $fraction) : string
	{
		// No se cuentan los administradores: revisar contenidos no es uso del sitio.
		if (Session::IsMegaUser())
			return self::OK;
		$video = (new VideoModel())->Find($videoId);
		if ($video === null || $video['Status'] !== 'P')
			return self::OK;
		$counts = self::CountsFor($event, $fraction, intval($video['FileBytes']));
		(new UsageModel())->Add($videoId, date('Y-m'), $counts['Plays'], $counts['Halves'], $counts['Ends'], $counts['Bytes']);
		return self::OK;
	}

	public static function CountsFor(string $event, float $fraction, int $fileBytes) : array
	{
		$counts = ['Plays' => 0, 'Halves' => 0, 'Ends' => 0, 'Bytes' => 0];
		if ($event === self::EVENT_PLAY)
			$counts['Plays'] = 1;
		else if ($event === self::EVENT_HALF)
			$counts['Halves'] = 1;
		else if ($event === self::EVENT_END)
			$counts['Ends'] = 1;
		else if ($event !== self::EVENT_BYTES)
			throw new PublicException('Suceso desconocido.');

		$limitedFraction = max(0, min(1, $fraction));
		$counts['Bytes'] = intval(round($fileBytes * $limitedFraction));
		return $counts;
	}
}
