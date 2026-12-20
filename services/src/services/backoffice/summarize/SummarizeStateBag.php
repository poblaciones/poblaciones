<?php

namespace helena\services\backoffice\summarize;

use helena\classes\StateBag;

class SummarizeStateBag extends StateBag
{
	public static function Create($datasetId, $sumColumnIds, $geographyId, $includeQuantity)
	{
		$ret = new SummarizeStateBag();
		$ret->Initialize();
		$ret->Set('datasetId', $datasetId);
		$ret->Set('sumColumnIds', $sumColumnIds);
		$ret->Set('geographyId', $geographyId);
		$ret->Set('includeQuantity', $includeQuantity);
		return $ret;
	}
}
