<?php

namespace helena\services\content\places;

use helena\db\content\PlaceModel;
use helena\services\common\BaseService;

/** El país dividido en provincias, para pintar el mapa de una cartografía. */
class CountryShapesService extends BaseService
{
	public function GetCountryShapes() : array
	{
		$model = new PlaceModel();
		foreach ($model->Levels() as $level)
		{
			if (intval($level['IsCountry']) === 1)
			{
				foreach ($model->ByLevel(intval($level['LevelId'])) as $country)
				{
					$silhouette = json_decode((string) $model->Silhouette(intval($country['PlaceId'])), true);
					if ($silhouette !== null)
						return ['Shapes' => $silhouette['neighbors']];
				}
			}
		}
		return ['Shapes' => []];
	}
}
