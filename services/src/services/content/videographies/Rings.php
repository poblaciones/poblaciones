<?php

namespace helena\services\content\videographies;

/** Contornos simplificados para los mapas de las videografías, a partir de la geometría en formato WKT. */
class Rings
{
	private const MAXIMUM_PARTS = 40;
	private const SMALLEST_PART = 0.004;
	private const SMALLEST_HOLE_IN_PARTS = 4;
	private const MINIMUM_DECIMALS = 2;

	/** $detail: cuántos tramos caben en la diagonal; a mayor número, contorno más fiel. */
	public static function FromWkt(string $wkt, int $detail) : array
	{
		$polygons = self::ParsePolygons($wkt);
		if (count($polygons) === 0)
			return [];
		$diagonal = self::Diagonal($polygons);
		if ($diagonal <= 0)
			return [];
		$tolerance = $diagonal / $detail;
		$decimals = max(self::MINIMUM_DECIMALS, 1 - intval(floor(log10($tolerance))));
		return self::SignificantRings(self::SimplifyPolygons($polygons, $tolerance), $decimals);
	}

	/** Cada polígono es una lista de anillos: el exterior y sus huecos. */
	private static function ParsePolygons(string $wkt) : array
	{
		$polygons = [];
		preg_match_all('/\(\(([^()]*(?:\)\s*,\s*\([^()]*)*)\)\)/', $wkt, $matches);
		foreach ($matches[1] as $body)
		{
			$rings = [];
			foreach (preg_split('/\)\s*,\s*\(/', $body) as $text)
			{
				$points = [];
				foreach (explode(',', $text) as $pair)
				{
					$coordinates = preg_split('/\s+/', trim($pair));
					$points[] = [floatval($coordinates[0]), floatval($coordinates[1])];
				}
				$rings[] = $points;
			}
			$polygons[] = $rings;
		}
		return $polygons;
	}

	private static function Diagonal(array $polygons) : float
	{
		$horizontal = [];
		$vertical = [];
		foreach ($polygons as $rings)
		{
			foreach ($rings[0] as $point)
			{
				$horizontal[] = $point[0];
				$vertical[] = $point[1];
			}
		}
		return hypot(max($horizontal) - min($horizontal), max($vertical) - min($vertical));
	}

	/** Las partes que la simplificación reduce a nada se descartan; si desaparecen todas, se usan sin simplificar. */
	private static function SimplifyPolygons(array $polygons, float $tolerance) : array
	{
		$simplified = [];
		foreach ($polygons as $rings)
		{
			$outer = self::SimplifyRing($rings[0], $tolerance);
			if (self::Area($outer) > 0)
			{
				$parts = [$outer];
				foreach (array_slice($rings, 1) as $hole)
					$parts[] = self::SimplifyRing($hole, $tolerance);
				$simplified[] = $parts;
			}
		}
		if (count($simplified) === 0)
			return $polygons;
		return $simplified;
	}

	private static function SignificantRings(array $polygons, int $decimals) : array
	{
		usort($polygons, fn($one, $other) => self::Area($other[0]) <=> self::Area($one[0]));
		$minimum = self::SMALLEST_PART * self::Area($polygons[0][0]);
		$result = [];
		foreach (array_slice($polygons, 0, self::MAXIMUM_PARTS) as $rings)
		{
			if (self::Area($rings[0]) >= $minimum)
			{
				$result[] = self::Rounded($rings[0], $decimals);
				foreach (array_slice($rings, 1) as $hole)
				{
					if (self::Area($hole) >= self::SMALLEST_HOLE_IN_PARTS * $minimum)
						$result[] = self::Rounded($hole, $decimals);
				}
			}
		}
		return $result;
	}

	/** El anillo se devuelve sin repetir el primer punto al final. */
	private static function Rounded(array $ring, int $decimals) : array
	{
		$points = [];
		foreach (array_slice($ring, 0, -1) as $point)
			$points[] = [round($point[0], $decimals), round($point[1], $decimals)];
		return $points;
	}

	private static function Area(array $ring) : float
	{
		$sum = 0;
		for ($i = 0; $i < count($ring) - 1; $i++)
			$sum += $ring[$i][0] * $ring[$i + 1][1] - $ring[$i + 1][0] * $ring[$i][1];
		return abs($sum) / 2;
	}

	/** Douglas-Peucker sin recursión. El anillo se parte en el punto más alejado del primero. */
	private static function SimplifyRing(array $ring, float $tolerance) : array
	{
		$last = count($ring) - 1;
		if ($last < 4)
			return $ring;
		$farthest = 0;
		$farthestDistance = 0;
		for ($i = 1; $i < $last; $i++)
		{
			$distance = hypot($ring[$i][0] - $ring[0][0], $ring[$i][1] - $ring[0][1]);
			if ($distance > $farthestDistance)
			{
				$farthest = $i;
				$farthestDistance = $distance;
			}
		}
		$keep = [0 => true, $farthest => true, $last => true];
		$pending = [[0, $farthest], [$farthest, $last]];
		while (count($pending) > 0)
		{
			[$from, $to] = array_pop($pending);
			$split = null;
			$maximum = $tolerance;
			for ($i = $from + 1; $i < $to; $i++)
			{
				$distance = self::DistanceToSegment($ring[$i], $ring[$from], $ring[$to]);
				if ($distance > $maximum)
				{
					$split = $i;
					$maximum = $distance;
				}
			}
			if ($split !== null)
			{
				$keep[$split] = true;
				$pending[] = [$from, $split];
				$pending[] = [$split, $to];
			}
		}
		ksort($keep);
		$result = [];
		foreach (array_keys($keep) as $i)
			$result[] = $ring[$i];
		return $result;
	}

	private static function DistanceToSegment(array $point, array $start, array $end) : float
	{
		$dx = $end[0] - $start[0];
		$dy = $end[1] - $start[1];
		$length = $dx * $dx + $dy * $dy;
		$position = 0;
		if ($length > 0)
			$position = max(0, min(1, (($point[0] - $start[0]) * $dx + ($point[1] - $start[1]) * $dy) / $length));
		return hypot($point[0] - $start[0] - $position * $dx, $point[1] - $start[1] - $position * $dy);
	}
}
