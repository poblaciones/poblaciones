<?php

namespace helena\services\content;

/** Trazo SVG en un cuadro de 400 × 400 a partir de polígonos en WKT, para la miniatura de una delimitación. */
class OutlinePath
{
	private const SIDE = 400;

	public static function Build(array $shapes) : ?string
	{
		$rings = [];
		foreach ($shapes as $wkt)
		{
			preg_match_all('/\(([-0-9][^()]*)\)/', (string) $wkt, $matches);
			foreach ($matches[1] as $ring)
				$rings[] = $ring;
		}
		$bounds = self::Bounds($rings);
		if ($bounds === null)
			return null;
		[$west, $south, $east, $north] = $bounds;
		// Un grado de longitud mide menos que uno de latitud al alejarse del ecuador.
		$flattening = cos(deg2rad(($south + $north) / 2));
		$size = max(($east - $west) * $flattening, $north - $south);
		if ($size <= 0)
			return null;

		$path = '';
		foreach ($rings as $ring)
		{
			$points = [];
			foreach (explode(',', $ring) as $pair)
			{
				[$x, $y] = explode(' ', trim($pair));
				$point = round(((float) $x - $west) * $flattening / $size * self::SIDE) . ' '
					. round(($north - (float) $y) / $size * self::SIDE);
				if (count($points) === 0 || $points[count($points) - 1] !== $point)
					$points[] = $point;
			}
			// Un recinto menor que un par de puntos de pantalla no se ve.
			if (count($points) > 3)
				$path .= 'M' . implode('L', $points) . 'z';
		}
		return $path;
	}

	private static function Bounds(array $rings) : ?array
	{
		$bounds = null;
		foreach ($rings as $ring)
		{
			foreach (explode(',', $ring) as $pair)
			{
				[$x, $y] = explode(' ', trim($pair));
				if ($bounds === null)
					$bounds = [(float) $x, (float) $y, (float) $x, (float) $y];
				$bounds = [min($bounds[0], (float) $x), min($bounds[1], (float) $y),
					max($bounds[2], (float) $x), max($bounds[3], (float) $y)];
			}
		}
		return $bounds;
	}
}
