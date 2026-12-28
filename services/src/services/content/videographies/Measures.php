<?php

namespace helena\services\content\videographies;

use InvalidArgumentException;

/** Medidas de valor único: tamaño del hogar, densidad, superficie, altitud, lluvia y temperatura. */
class Measures
{
	private const DENSIDADES = [[1, 'muy_baja'], [10, 'baja'], [100, 'media'], [1000, 'alta'], [INF, 'muy_alta']];
	private const ALTITUDES = [[150, 'llanura'], [600, 'ondulado'], [1500, 'serrano'], [INF, 'montanoso']];
	private const DESNIVELES = [[250, 'bajo'], [1000, 'medio'], [INF, 'alto']];
	private const LLUVIAS = [[300, 'escasa'], [600, 'baja'], [1000, 'media'], [INF, 'alta']];
	private const AMPLITUDES = [[10, 'pequena'], [14, 'moderada'], [INF, 'marcada']];
	private const CAMBIO_DE_TAMANO = 0.15;

	private Places $lugares;
	private string $tipo;
	private array $lugar;
	private Strategies $estrategias;

	public function __construct(Places $lugares, string $tipo, array $lugar, Strategies $estrategias)
	{
		$this->lugares = $lugares;
		$this->tipo = $tipo;
		$this->lugar = $lugar;
		$this->estrategias = $estrategias;
	}

	public function Calcular(array $ficha): ?array
	{
		switch ($ficha['medida'])
		{
			case 'personas_por_hogar':
				return $this->PersonasPorHogar($ficha);
			case 'densidad':
				if ($this->lugar['superficie'] <= 0)
					return null;
				$valor = $this->lugar['poblacion'][$this->lugares->AnioActual()] / $this->lugar['superficie'];
				return $this->Resultado(Strategies::Tramo($valor, self::DENSIDADES), ['valor' => $valor, 'icono' => $ficha['icono']]);
			case 'superficie':
				if ($this->lugar['superficie'] <= 0)
					return null;
				return $this->Superficie();
		}
		if ($this->lugar['clima'] === null)
			return null;
		return $this->DelClima($ficha['medida'], $this->lugar['clima']);
	}

	private function Resultado(string $caso, array $datos, array $variables = []): array
	{
		return ['caso' => $caso, 'variables' => $variables, 'puntaje' => 1, 'datos' => $datos];
	}

	private function PersonasPorHogar(array $ficha): ?array
	{
		$serie = [];
		foreach ($this->lugar['hogares'] as $anio => $hogares)
		{
			if ($hogares >= 100 && isset($this->lugar['poblacion'][$anio]))
				$serie[(string) $anio] = $this->lugar['poblacion'][$anio] / $hogares;
		}
		if (count($serie) < 2 || !isset($serie[$this->lugares->AnioActual()]))
			return null;
		$desde = (string) array_key_first($serie);
		$cambio = $serie[$this->lugares->AnioActual()] - $serie[$desde];
		$caso = 'estable';
		if ($cambio <= -self::CAMBIO_DE_TAMANO)
			$caso = 'baja';
		elseif ($cambio >= self::CAMBIO_DE_TAMANO)
			$caso = 'sube';
		return $this->Resultado($caso, ['serie' => $serie, 'icono' => $ficha['icono']], ['desde' => $desde, 'hasta' => $this->lugares->AnioActual()]);
	}

	private function Superficie(): array
	{
		$superficie = $this->lugar['superficie'];
		$valores = $this->lugares->Distribucion($this->tipo, $this->lugar, 'superficie', fn($par) => $par['superficie']);
		$cantidad = count($valores);
		$puesto = 1 + count(array_filter($valores, fn($otra) => $otra > $superficie));
		$caso = 'simple';
		if ($cantidad >= 5)
		{
			$caso = Strategies::Tramo($puesto / $cantidad, [[0.25, 'alto'], [0.75, 'medio'], [1, 'bajo']]);
			if ($puesto === 1)
				$caso = 'primero';
		}
		return $this->Resultado($caso, ['superficie' => $superficie], $this->estrategias->VariablesDePares());
	}

	private function DelClima(string $medida, array $clima): array
	{
		switch ($medida)
		{
			case 'altitud':
				$relieve = Strategies::Tramo($clima['altitud'], self::ALTITUDES);
				return $this->Resultado($relieve, ['altitud' => $clima['altitud'], 'relieve' => $relieve]);
			case 'desnivel':
				$desnivel = $clima['altitud_maxima'] - $clima['altitud_minima'];
				return $this->Resultado(Strategies::Tramo($desnivel, self::DESNIVELES), ['minima' => $clima['altitud_minima'], 'maxima' => $clima['altitud_maxima']]);
			case 'estaciones':
				return $this->Resultado(self::CasoDeEstaciones($clima['lluvias']), ['lluvias' => $clima['lluvias'], 'temperaturas' => $clima['temperaturas']]);
			case 'lluvia_anual':
				return $this->Resultado(Strategies::Tramo($clima['lluvia_anual'], self::LLUVIAS), ['valor' => $clima['lluvia_anual']]);
			case 'temperatura':
				$amplitud = $clima['temperaturas']['1'] - $clima['temperaturas']['7'];
				return $this->Resultado(Strategies::Tramo($amplitud, self::AMPLITUDES), ['enero' => $clima['temperaturas']['1'], 'julio' => $clima['temperaturas']['7']]);
		}
		throw new InvalidArgumentException('La medida «' . $medida . '» no existe.');
	}

	private static function CasoDeEstaciones(array $lluvias): string
	{
		if ($lluvias['1'] >= 1.5 * $lluvias['7'])
			return 'verano';
		if ($lluvias['7'] >= 1.5 * $lluvias['1'])
			return 'invierno';
		return 'parejo';
	}
}
