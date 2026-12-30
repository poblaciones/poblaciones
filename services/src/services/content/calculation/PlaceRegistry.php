<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\db\content\PlaceCalculationModel;
use helena\services\content\Slug;

/** Mantiene en content_place un registro por cada ítem de los recortes con nivel habilitado. */
class PlaceRegistry
{
	public function Rebuild() : void
	{
		$model = new PlaceCalculationModel();
		$model->DeleteOrphanPlaces();
		foreach ($model->EnabledLevels() as $level)
		{
			$model->DeletePlacesOutside(intval($level['Id']), $model->RegionIdsOfBoundary($level['BoundaryId']));
			foreach ($this->ItemsOfLevel($level, $model) as $item)
				$model->SavePlace(intval($item['Id']), intval($level['Id']), $item['Caption'], self::SearchText([$item['Caption']]));
		}
	}

	/** Cuántos lugares agregaría, quitaría o modificaría Rebuild, sin modificar nada. */
	public function Differences() : array
	{
		$model = new PlaceCalculationModel();
		$expected = [];
		foreach ($model->EnabledLevels() as $level)
		{
			foreach ($this->ItemsOfLevel($level, $model) as $item)
				$expected[intval($item['Id'])] = ['LevelId' => intval($level['Id']), 'Caption' => $item['Caption']];
		}
		return self::Compare($expected, $model->RegisteredPlaces());
	}

	/** $expected va indexado por ítem; $registered es la lista de lugares guardados. */
	public static function Compare(array $expected, array $registered) : array
	{
		$removed = 0;
		$changed = 0;
		foreach ($registered as $place)
		{
			$itemId = intval($place['ItemId']);
			if (!isset($expected[$itemId]))
				$removed++;
			else
			{
				if ($expected[$itemId]['LevelId'] !== intval($place['LevelId']) || $expected[$itemId]['Caption'] !== $place['Caption'])
					$changed++;
				unset($expected[$itemId]);
			}
		}
		return ['New' => count($expected), 'Removed' => $removed, 'Changed' => $changed];
	}

	private function ItemsOfLevel(array $level, PlaceCalculationModel $model) : array
	{
		$items = $model->ItemsOfRegions($model->RegionIdsOfBoundary($level['BoundaryId']));
		if (intval($level['IsCountry']) !== 1)
			return $items;

		$countryId = intval(App::Settings()->Map()->CurrentCountryId);
		$country = [];
		foreach ($items as $item)
		{
			if (intval($item['Id']) === $countryId)
			{
				$caption = App::Settings()->Content()->CountryName;
				if ($caption !== '')
					$item['Caption'] = $caption;
				$country[] = $item;
			}
		}
		return $country;
	}

	/** Nombres sin acentos ni mayúsculas, separados por espacios. */
	public static function SearchText(array $captions) : string
	{
		$words = [];
		foreach ($captions as $caption)
			$words[] = str_replace('-', ' ', Slug::FromCaption($caption));
		return substr(implode(' ', $words), 0, 255);
	}
}
