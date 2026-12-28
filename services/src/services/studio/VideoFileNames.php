<?php

namespace helena\services\studio;

use helena\db\content\VideoModel;
use helena\services\content\MediaStorage;
use helena\services\content\Slug;

/**
 * Nombre de los archivos de cada video: «prefijo del tipo» + título. Los cortos derivados de un video largo
 * llevan el nombre de este con «_reel». Las mismas reglas están en py/content/prepare_videos.py.
 */
class VideoFileNames
{
	private const MAX_TITLE_LENGTH = 70;
	private const REEL_SUFFIX = '_reel';

	public static function FromTitle(string $prefix, string $caption) : string
	{
		$name = str_replace('-', '_', Slug::FromCaption($caption, self::MAX_TITLE_LENGTH));
		if ($name === $prefix || str_starts_with($name, $prefix . '_'))
			return $name;
		return $prefix . '_' . $name;
	}

	/** Deja los archivos del video, y los de sus cortos, con el nombre que corresponde a sus datos actuales. */
	public function Apply(int $videoId) : void
	{
		$model = new VideoModel();
		$video = $model->Find($videoId);
		$this->RenameFiles($video);
		foreach ($model->IdsDerivedFrom($videoId) as $shortId)
			$this->RenameFiles($model->Find($shortId));
	}

	public static function FolderFor(array $video) : string
	{
		if (intval($video['IsVertical']) === 1)
			return MediaStorage::REELS;
		return MediaStorage::TUTORIALS;
	}

	/** «carpeta/nombre», sin extensión y libre de repeticiones. */
	public function PathFor(array $video) : string
	{
		$model = new VideoModel();
		$base = self::FolderFor($video) . '/' . $this->NameFor($video);
		$path = $base;
		$number = 2;
		while ($model->FileNameIsTaken($path, intval($video['Id'])))
		{
			$path = $base . '_' . $number;
			$number++;
		}
		return $path;
	}

	private function NameFor(array $video) : string
	{
		$isVertical = intval($video['IsVertical']) === 1;
		if ($isVertical && $video['LongVideoId'] !== null)
		{
			$longVideo = (new VideoModel())->Find(intval($video['LongVideoId']));
			if ($longVideo['File'] !== null)
				return pathinfo($longVideo['File'], PATHINFO_FILENAME) . self::REEL_SUFFIX;
			return self::FromTitle($longVideo['FilePrefix'], $longVideo['Caption']) . self::REEL_SUFFIX;
		}
		$name = self::FromTitle($video['FilePrefix'], $video['Caption']);
		if ($isVertical)
			return $name . self::REEL_SUFFIX;
		return $name;
	}

	private function RenameFiles(array $video) : void
	{
		if ($video['File'] === null && $video['Cover'] === null)
			return;
		$path = $this->PathFor($video);
		$storage = MediaStorage::FromProjectStorage();
		$values = [];
		foreach (['cvi_file' => $video['File'], 'cvi_cover' => $video['Cover']] as $column => $current)
		{
			if ($current !== null)
			{
				$target = $path . '.' . pathinfo($current, PATHINFO_EXTENSION);
				if ($target !== $current)
				{
					$storage->Move($current, $target);
					$values[$column] = $target;
				}
			}
		}
		if (count($values) > 0)
			(new VideoModel())->Update(intval($video['Id']), $values);
	}
}
