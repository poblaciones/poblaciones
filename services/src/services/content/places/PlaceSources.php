<?php

namespace helena\services\content\places;

use helena\classes\Links;
use helena\db\content\PlaceModel;

/** Pie «Fuentes»: las cartografías de lo que se está mostrando. */
class PlaceSources
{
	/** @param array $shown pares [medida, edición] */
	public static function Build(PlaceModel $model, PlaceValues $values, array $shown) : array
	{
		$pairs = [];
		foreach ($shown as [$measure, $edition])
		{
			if ($measure['Kind'] === 'R')
				$measure = $values->CountMeasureOf($measure);
			foreach ($measure['Categories'] as $category)
				$pairs[] = [$category['Id'], $edition];
		}
		$sources = [];
		foreach ($model->SourceWorks($pairs) as $work)
		{
			$work['Url'] = Links::GetWorkStableUrl(Links::GetWorkUrl($work['Id']), $work['Id']);
			$sources[] = $work;
		}
		return $sources;
	}
}
