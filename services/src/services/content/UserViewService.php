<?php

namespace helena\services\content;

use helena\classes\Account;
use helena\db\content\UserViewModel;
use helena\services\common\BaseService;
use minga\framework\PublicException;

/** Lo visto por quien inició sesión. Las fechas se intercambian en ISO 8601 y se guardan en UTC. */
class UserViewService extends BaseService
{
	private const MAX_ENTRIES = 500;
	private const CONTENT_PATTERN = '#^(video|videography|place|work|boundary|sound)/[a-z0-9/_-]{1,50}$#D';

	public function Sync(string $itemsJson) : array
	{
		$items = json_decode($itemsJson, true);
		if (!is_array($items) || count($items) > self::MAX_ENTRIES)
			throw new PublicException('La lista de contenidos vistos no es válida.');
		$userId = Account::Current()->GetUserId();
		$model = new UserViewModel();
		foreach ($items as $content => $date)
			$model->Save($userId, self::ValidContent($content), self::ToDatabaseDate($date));
		$ret = [];
		foreach ($model->ForUser($userId, self::MAX_ENTRIES) as $row)
			$ret[$row['Content']] = str_replace(' ', 'T', $row['Date']) . '.000Z';
		return ['Items' => (object) $ret];
	}

	public static function ValidContent(mixed $content) : string
	{
		if (!is_string($content) || preg_match(self::CONTENT_PATTERN, $content) !== 1)
			throw new PublicException('El contenido visto no es válido.');
		return $content;
	}

	public static function ToDatabaseDate(mixed $date) : string
	{
		$parsed = false;
		if (is_string($date))
			$parsed = strtotime($date);
		if ($parsed === false)
			throw new PublicException('La fecha no es válida.');
		return gmdate('Y-m-d H:i:s', min($parsed, time()));
	}
}
