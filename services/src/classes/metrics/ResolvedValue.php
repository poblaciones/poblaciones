<?php

namespace helena\classes\metrics;

/**
 * Valor final de una variable a partir de lo que se guarda por área: Value (término de datos) y
 * Total (término de normalización). Lo comparten el sitio de contenidos y el conector MCP.
 */
class ResolvedValue
{
	/** Si la variable está normalizada, Value × escala / Total. */
	public static function ResolveRatio($value, $total, $scale): ?float
	{
		if ($value === null || $total === null)
			return null;
		$totalNumber = floatval($total);
		if ($totalNumber == 0.0)
			return null;
		$scaleNumber = 1.0;
		if ($scale !== null && floatval($scale) != 0.0)
			$scaleNumber = floatval($scale);
		return floatval($value) * $scaleNumber / $totalNumber;
	}
}
