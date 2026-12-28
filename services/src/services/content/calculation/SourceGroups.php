<?php

namespace helena\services\content\calculation;

/** Junta las variables que forman un mismo dato (categoría y edición). No accede a la base. */
class SourceGroups
{
	/** Primero la medida de referencia y después los hogares: las demás se filtran contra ellas. */
	public static function Build(array $sources, string $referenceMeasure) : array
	{
		$groups = [];
		foreach ($sources as $source)
		{
			// Indicadores distintos de un mismo censo comparten dataset y sus variables pueden sumarse o restarse.
			$key = $source['CategoryId'] . '-' . $source['Edition'] . '-' . $source['DatasetTable'];
			if (!array_key_exists($key, $groups))
			{
				$groups[$key] = [
					'CategoryId' => intval($source['CategoryId']), 'MeasureKey' => $source['MeasureKey'], 'Kind' => $source['Kind'],
					'Edition' => $source['Edition'], 'VersionId' => intval($source['VersionId']),
					'DatasetTable' => $source['DatasetTable'], 'IsComplement' => intval($source['IsComplement']) === 1,
					'Terms' => [],
				];
			}
			$valueLabelId = null;
			if (isset($source['ValueLabelId']))
				$valueLabelId = intval($source['ValueLabelId']);
			$groups[$key]['Terms'][] = ['VariableId' => intval($source['VariableId']), 'Factor' => intval($source['Factor']),
				'ValueLabelId' => $valueLabelId];
		}
		$reference = [];
		$others = [];
		foreach (array_values($groups) as $group)
		{
			if ($group['MeasureKey'] === $referenceMeasure)
				$reference[] = $group;
			else
				$others[] = $group;
		}
		return array_merge($reference, $others);
	}

	/** Cantidad y base que se guardan a partir de la fila agregada. */
	public static function ValueAndTotal(array $group, array $row) : array
	{
		if ($group['Kind'] === 'C')
			return [floatval($row['Elements']), null];
		if ($group['Kind'] === 'T')
			return [floatval($row['Value']), null];
		$value = floatval($row['Value']);
		$total = floatval($row['Total']);
		if ($group['IsComplement'])
			$value = $total - $value;
		return [$value, $total];
	}
}
