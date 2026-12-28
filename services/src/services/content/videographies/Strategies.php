<?php

namespace helena\services\content\videographies;

use InvalidArgumentException;

/** Cada estrategia devuelve null sin datos suficientes; si no, el caso, las variables de la frase,
 *  el puntaje de interés y los datos de la imagen. */
class Strategies
{
	private const MINIMOS = ['hogares' => 100, 'personas' => 250, 'escuelas' => 1];
	private const MINIMO_EN_PARTES = 0.6;
	private const PARES_MINIMOS = 10;
	private const DIFERENCIA_RELATIVA = 0.08;
	private const DIFERENCIA_ABSOLUTA = 1.0;

	private Definitions $definiciones;
	private Places $lugares;
	private string $tipo;
	private array $lugar;
	private array $delimitacion;

	public function __construct(Definitions $definiciones, Places $lugares, string $tipo, array $lugar)
	{
		$this->definiciones = $definiciones;
		$this->lugares = $lugares;
		$this->tipo = $tipo;
		$this->lugar = $lugar;
		$this->delimitacion = $definiciones->Delimitacion($tipo, $lugar['provincia']);
	}

	public function Calcular(array $ficha): ?array
	{
		// La pirámide necesita las edades por sexo, que no todos los lugares tienen.
		if (isset($ficha['recurso']) && $ficha['recurso'] === 'piramide' && !isset($this->lugar['edades']))
			return null;
		switch ($ficha['estrategia'])
		{
			case 'proporcion':
				return $this->Proporcion($ficha);
			case 'evolucion':
				return $this->Evolucion($ficha);
			case 'comparacion':
				return $this->Comparacion($ficha);
			case 'posicion':
				return $this->Posicion($ficha['indicador']);
			case 'cruce':
				return $this->Cruce($ficha);
			case 'composicion':
				return $this->Composicion($ficha);
			case 'partes':
				return $this->Partes($ficha['indicador']);
			case 'poblacion_por_partes':
				return $this->PoblacionPorPartes();
			case 'tamano':
				return $this->Tamano(isset($ficha['sin_pares']));
			case 'crecimiento':
				return $this->Crecimiento($ficha);
			case 'ritmo':
				return $this->Ritmo();
			case 'etapas':
				return $this->Etapas();
			case 'establecimientos':
				return $this->Establecimientos($ficha);
			case 'medida':
				return (new Measures($this->lugares, $this->tipo, $this->lugar, $this))->Calcular($ficha);
		}
		throw new InvalidArgumentException('La estrategia «' . $ficha['estrategia'] . '» no existe.');
	}

	// ---- Valores -----------------------------------------------------------------------------------------------

	private function BaseMinima(string $clave): float
	{
		$indicador = $this->definiciones->indicadores[$clave];
		if (isset($indicador['minimo']))
			return $indicador['minimo'];
		foreach (self::MINIMOS as $palabra => $minimo)
		{
			if (str_contains($indicador['base'], $palabra))
				return $minimo;
		}
		return self::MINIMOS['hogares'];
	}

	/** Serie de un indicador en un lugar: año => [porcentaje, cantidad, base], solo con las bases suficientes. */
	public function Serie(string $clave, array $lugar, float $factorDelMinimo = 1): array
	{
		$serie = [];
		if (!isset($lugar['indicadores'][$clave]))
			return $serie;
		$indicador = $this->definiciones->indicadores[$clave];
		$excluidas = [];
		if (isset($indicador['series_excluidas']))
			$excluidas = $indicador['series_excluidas'];
		foreach ($lugar['indicadores'][$clave] as $anio => [$cantidad, $base])
		{
			// Si cambió el territorio, la diferencia entre censos no describe a la población.
			$cambioElTerritorio = isset($lugar['comparable'][$anio]) && !$lugar['comparable'][$anio];
			if ($base >= $this->BaseMinima($clave) * $factorDelMinimo && $cantidad <= $base && !$cambioElTerritorio && !in_array((string) $anio, $excluidas, true))
				$serie[(string) $anio] = [100 * $cantidad / $base, $cantidad, $base];
		}
		return $serie;
	}

	/** Último valor del indicador; exige que sea del último relevamiento que existe para el país. */
	public function Ultimo(string $clave, array $lugar, float $factorDelMinimo = 1): ?float
	{
		$serie = $this->Serie($clave, $lugar, $factorDelMinimo);
		$anio = $this->UltimoAnio($clave);
		if (!isset($serie[$anio]))
			return null;
		return $serie[$anio][0];
	}

	/** Año del último relevamiento del indicador; cadena vacía si las bases cargadas no lo incluyen. */
	private function UltimoAnio(string $clave): string
	{
		$indicadores = $this->lugares->Pais()['indicadores'];
		if (!isset($indicadores[$clave]))
			return '';
		$anios = array_keys($indicadores[$clave]);
		return (string) max($anios);
	}

	private function Voz(string $clave): array
	{
		return $this->definiciones->indicadores[$clave]['voz'];
	}

	private function DelAmbito(): string
	{
		$ambito = $this->definiciones->delimitaciones[$this->tipo]['ambito'];
		if ($ambito === 'pais')
			return 'del país';
		if ($ambito === 'localidad')
			return 'de la ciudad';
		$ciudadAutonoma = $this->definiciones->CiudadAutonoma($this->lugar['provincia']);
		if ($ciudadAutonoma !== null)
			return $ciudadAutonoma['voz']['del_lugar'];
		return 'de la provincia';
	}

	public function VariablesDePares(): array
	{
		$pares = $this->delimitacion['voz']['pares'];
		$genero = $this->definiciones->Delimitacion($this->tipo, $this->lugar['provincia'])['genero'];
		$articulo = 'los';
		$articuloSingular = 'el';
		$formas = ['extenso' => 'extenso', 'extensos' => 'extensos', 'pequenos' => 'pequeños'];
		if ($genero === 'f')
		{
			$articulo = 'las';
			$articuloSingular = 'la';
			$formas = ['extenso' => 'extensa', 'extensos' => 'extensas', 'pequenos' => 'pequeñas'];
		}
		return $formas + [
			'los_pares' => $articulo . ' ' . $pares . ' ' . $this->DelAmbito(),
			'los_pares_simple' => $articulo . ' ' . $pares,
			'articulo_par' => $articuloSingular . ' ' . Language::Singular($pares),
			'del_ambito' => $this->DelAmbito(),
			'genero' => $genero,
			'par' => Language::Singular($pares),
		];
	}

	/** Ámbitos contra los que se compara, con su dato y su nombre: ciudad, provincia o país. */
	private function Referencias(): array
	{
		$referencias = [];
		$ciudadAutonoma = $this->definiciones->CiudadAutonoma($this->lugar['provincia']);
		foreach ($this->delimitacion['referencias'] as $nivel)
		{
			if ($nivel === 'pais')
				$referencias[] = ['lugar' => $this->lugares->Pais(), 'nombre' => $this->lugares->Pais()['nombre'], 'la_de' => 'la del país', 'del' => 'del país', 'ambito' => 'el país'];
			elseif ($nivel === 'provincia' && $ciudadAutonoma !== null)
				$referencias[] = $this->ReferenciaDeCiudadAutonoma($ciudadAutonoma['voz']);
			elseif ($nivel === 'provincia')
				$referencias[] = ['lugar' => $this->lugares->Provincia($this->lugar['provincia']), 'nombre' => $this->lugares->Provincia($this->lugar['provincia'])['nombre'], 'la_de' => 'la de la provincia', 'del' => 'de la provincia', 'ambito' => 'la provincia'];
			elseif ($nivel === 'ciudad' && $this->lugar['ciudad'] !== null && $ciudadAutonoma === null)
			{
				$ciudad = $this->lugares->Obtener('localidades', $this->lugar['ciudad']);
				$referencias[] = ['lugar' => $ciudad, 'nombre' => $ciudad['nombre'], 'la_de' => 'la de la ciudad', 'del' => 'de la ciudad', 'ambito' => 'la ciudad'];
			}
		}
		return $referencias;
	}

	private function ReferenciaDeCiudadAutonoma(array $voz): array
	{
		return ['lugar' => $this->lugares->Provincia($this->lugar['provincia']), 'nombre' => preg_replace('/^la /u', '', $voz['lugar']),
			'la_de' => 'la de ' . $voz['lugar'], 'del' => $voz['del_lugar'], 'ambito' => $voz['lugar']];
	}

	private static function Relacion(float $valor, float $referencia): string
	{
		$diferencia = $valor - $referencia;
		if (abs($diferencia) < self::DIFERENCIA_ABSOLUTA || abs($diferencia) / max($referencia, 0.1) < self::DIFERENCIA_RELATIVA)
			return 'similar';
		if ($diferencia > 0)
			return 'mayor';
		return 'menor';
	}

	// ---- Estrategias sobre un indicador ------------------------------------------------------------------------

	private function Proporcion(array $ficha): ?array
	{
		$clave = $ficha['indicador'];
		$serie = $this->Serie($clave, $this->lugar);
		$anio = $this->UltimoAnio($clave);
		if (!isset($serie[$anio]))
			return null;
		[$porcentaje, $cantidad, $base] = $serie[$anio];
		$voz = $this->Voz($clave);
		[$proporcion, $numero] = Language::Proporcion($porcentaje, $voz['unidad']);
		$caso = 'unico';
		if (isset($ficha['casos_por_valor']))
			$caso = self::Tramo($porcentaje, $ficha['casos_por_valor']);
		return [
			'caso' => $caso,
			'variables' => ['proporcion' => $proporcion, 'predicado' => $voz[$numero], 'hasta' => $anio],
			'puntaje' => 1,
			'datos' => ['indicador' => $clave, 'anio' => $anio, 'valor' => $porcentaje, 'cantidad' => $cantidad, 'base' => $base],
		];
	}

	public static function Tramo(float $valor, array $tramos): string
	{
		foreach ($tramos as [$hasta, $caso])
		{
			if ($valor <= $hasta)
				return $caso;
		}
		return end($tramos)[1];
	}

	private function Evolucion(array $ficha): ?array
	{
		$clave = $ficha['indicador'];
		$serie = $this->Serie($clave, $this->lugar);
		if (count($serie) < 2 || !isset($serie[$this->UltimoAnio($clave)]))
			return null;
		$anios = array_map('strval', array_keys($serie));
		$valores = array_column($serie, 0);
		$minimo = $this->definiciones->indicadores[$clave]['cambio_minimo'];
		$cambio = end($valores) - $valores[0];
		return [
			'caso' => self::CasoDeEvolucion($valores, $minimo),
			'variables' => ['sujeto' => $this->Voz($clave)['sujeto'], 'desde' => $anios[0], 'hasta' => end($anios)],
			'puntaje' => abs($cambio) / $minimo,
			'datos' => ['indicador' => $clave, 'serie' => $serie],
		];
	}

	private static function CasoDeEvolucion(array $valores, float $minimo): string
	{
		$primero = $valores[0];
		$ultimo = end($valores);
		if (abs($ultimo - $primero) < $minimo)
			return 'estable';
		$razon = $ultimo / max($primero, 0.1);
		$esConfiable = $primero >= 1.5;
		$esSostenida = count($valores) >= 3;
		for ($posicion = 1; $posicion < count($valores); $posicion++)
		{
			$paso = $valores[$posicion] - $valores[$posicion - 1];
			if ($paso * ($ultimo - $primero) <= 0)
				$esSostenida = false;
		}
		if ($razon > 1)
		{
			if ($esConfiable && $razon >= 2.2)
				return 'triplico';
			if ($esConfiable && $razon >= 1.95)
				return 'duplico';
			if ($esConfiable && $razon >= 1.75)
				return 'casi_duplico';
			if ($esSostenida)
				return 'sube_siempre';
			return 'sube';
		}
		if ($razon <= 0.45)
			return 'menos_de_la_mitad';
		if ($razon <= 0.54)
			return 'mitad';
		if ($esSostenida)
			return 'baja_siempre';
		return 'baja';
	}

	private function Comparacion(array $ficha): ?array
	{
		$clave = $ficha['indicador'];
		$valor = $this->Ultimo($clave, $this->lugar);
		if ($valor === null)
			return null;
		$items = [['nombre' => $this->lugar['nombre'], 'ambito' => $this->delimitacion['voz']['lugar'], 'valor' => $valor]];
		$grupos = [];
		$puntaje = 0.2;
		foreach ($this->Referencias() as $referencia)
		{
			$otro = $this->Ultimo($clave, $referencia['lugar']);
			if ($otro !== null)
			{
				$items[] = ['nombre' => $referencia['nombre'], 'ambito' => $referencia['ambito'], 'valor' => $otro];
				$grupos[self::Relacion($valor, $otro)][] = $referencia['la_de'];
				$puntaje = max($puntaje, abs($valor - $otro) / max(0.1 * $otro, 1));
			}
		}
		if (count($items) < 2)
			return null;
		$enlaces = ['mayor' => ['mayor que ', ' y que '], 'similar' => ['similar a ', ' y a '], 'menor' => ['menor que ', ' y que ']];
		$relaciones = [];
		foreach ($grupos as $relacion => $nombres)
			$relaciones[] = $enlaces[$relacion][0] . implode($enlaces[$relacion][1], $nombres);
		return [
			'caso' => 'unico',
			'variables' => ['sujeto' => $this->Voz($clave)['sujeto'], 'relaciones' => implode(' y ', $relaciones), 'hasta' => $this->UltimoAnio($clave)],
			'puntaje' => $puntaje,
			'datos' => ['indicador' => $clave, 'anio' => $this->UltimoAnio($clave), 'items' => $items],
		];
	}

	private function Posicion(string $clave): ?array
	{
		$valor = $this->Ultimo($clave, $this->lugar);
		$esSensible = isset($this->definiciones->indicadores[$clave]['sensible']);
		if ($valor === null || $esSensible)
			return null;
		$valores = $this->lugares->Distribucion($this->tipo, $this->lugar, $clave, fn($par) => $this->Ultimo($clave, $par));
		$cantidad = count($valores);
		if ($cantidad < self::PARES_MINIMOS)
			return null;
		$menores = count(array_filter($valores, fn($otro) => $otro < $valor));
		$percentil = $menores / ($cantidad - 1);
		$caso = self::CasoDePosicion($percentil);
		if ($this->SenalaUnaCarencia($clave, $caso))
			return null;
		$referencia = $this->Referencias()[0];
		$sujeto = $this->Voz($clave)['sujeto'];
		return [
			'caso' => $caso,
			'variables' => ['sujeto' => $sujeto, 'de_sujeto' => str_replace('la proporción ', '', $sujeto)] + $this->VariablesDePares(),
			'puntaje' => abs($percentil - 0.5) * 4,
			'datos' => [
				'indicador' => $clave, 'anio' => $this->UltimoAnio($clave), 'valor' => $valor, 'valores' => $valores,
				'referencia' => ['nombre' => $referencia['nombre'], 'valor' => $this->Ultimo($clave, $referencia['lugar'])],
			],
		];
	}

	private static function CasoDePosicion(float $percentil): string
	{
		if ($percentil >= 1)
			return 'maxima';
		if ($percentil <= 0)
			return 'minima';
		if ($percentil >= 0.85)
			return 'alta';
		if ($percentil <= 0.15)
			return 'baja';
		return 'intermedia';
	}

	private function SenalaUnaCarencia(string $clave, string $caso): bool
	{
		$indicador = $this->definiciones->indicadores[$clave];
		if (!isset($indicador['destacar']))
			return false;
		if ($indicador['destacar'] === 'altos')
			return in_array($caso, ['baja', 'minima'], true);
		return in_array($caso, ['alta', 'maxima'], true);
	}

	private function Cruce(array $ficha): ?array
	{
		$uno = $this->Serie($ficha['indicador'], $this->lugar);
		$dos = $this->Serie($ficha['indicador_dos'], $this->lugar);
		$anios = array_map('strval', array_keys(array_intersect_key($uno, $dos)));
		if (count($anios) < 2 || end($anios) !== $this->UltimoAnio($ficha['indicador']))
			return null;
		$desde = $anios[0];
		$hasta = end($anios);
		$distanciaInicial = $uno[$desde][0] - $dos[$desde][0];
		$distanciaFinal = $uno[$hasta][0] - $dos[$hasta][0];
		// Las frases suponen que el primer indicador empezó por encima del segundo.
		if ($distanciaInicial < 1)
			return null;
		$caso = 'paralelos';
		if ($distanciaFinal < -1)
			$caso = 'se_cruzaron';
		elseif ($distanciaFinal < $distanciaInicial - 4)
			$caso = 'se_acercaron';
		elseif ($distanciaFinal > $distanciaInicial + 4)
			$caso = 'se_alejaron';
		return [
			'caso' => $caso,
			'variables' => ['desde' => $desde, 'hasta' => $hasta, 'sujeto' => $this->Voz($ficha['indicador'])['sujeto'], 'sujeto_dos' => $this->Voz($ficha['indicador_dos'])['sujeto']],
			'puntaje' => abs($distanciaFinal - $distanciaInicial) / 4,
			'datos' => ['indicador' => $ficha['indicador'], 'indicador_dos' => $ficha['indicador_dos'], 'uno' => $uno, 'dos' => $dos, 'anios' => $anios],
		];
	}

	private function Composicion(array $ficha): ?array
	{
		$items = [];
		foreach ($ficha['partes'] as $clave)
		{
			$serie = $this->Serie($clave, $this->lugar);
			$anio = $this->UltimoAnio($clave);
			if (!isset($serie[$anio]))
				return null;
			if (isset($ficha['minimo']) && $serie[$anio][2] < $ficha['minimo'])
				return null;
			$items[$clave] = ['clave' => $clave, 'valor' => $serie[$anio][0], 'cantidad' => $serie[$anio][1], 'base' => $serie[$anio][2]];
		}
		$suma = !isset($ficha['suma']) || $ficha['suma'];
		return [
			'caso' => $this->CasoDeComposicion($ficha, $items, $suma),
			'variables' => ['hasta' => $anio],
			'puntaje' => 1,
			'datos' => ['items' => array_values($items), 'suma' => $suma, 'anio' => $anio],
		];
	}

	private function CasoDeComposicion(array $ficha, array $items, bool $suma): string
	{
		$valores = array_column($items, 'valor', 'clave');
		if (isset($ficha['comparar']))
		{
			[$uno, $otro] = $ficha['comparar'];
			$relacion = self::Relacion($valores[$uno], $valores[$otro]);
			return ['mayor' => 'primero', 'similar' => 'parejo', 'menor' => 'segundo'][$relacion];
		}
		if (!$suma && min($valores) >= 88)
			return 'todos_altos';
		arsort($valores);
		$claves = array_keys($valores);
		$margen = $valores[$claves[0]] - $valores[$claves[1]];
		if ($margen < 2.5 && isset($ficha['voz']['parejo']))
			return 'parejo';
		$sinMayoria = $claves[0] . '_sin_mayoria';
		if ($valores[$claves[0]] < 50 && isset($ficha['voz'][$sinMayoria]))
			return $sinMayoria;
		return $claves[0];
	}

	// ---- Estrategias sobre las partes --------------------------------------------------------------------------

	private function LugaresDeLasPartes(): array
	{
		if ($this->delimitacion['partes'] === null)
			return [];
		$partes = [];
		foreach ($this->lugar['partes'] as $id)
			$partes[$id] = $this->lugares->Obtener($this->delimitacion['partes']['tipo'], (string) $id);
		return $partes;
	}

	private function VariablesDePartes(): array
	{
		$partes = $this->delimitacion['partes'];
		$singular = Language::Singular($partes['plural']);
		if ($partes['genero'] === 'f')
			return ['partes' => $partes['plural'], 'los_partes' => 'las ' . $partes['plural'], 'el_parte' => 'la ' . $singular, 'una_parte' => 'una ' . $singular, 'una_misma_parte' => 'una misma ' . $singular,
				'algunas_partes' => 'algunas ' . $partes['plural'], 'varias_partes' => 'varias ' . $partes['plural'], 'otras' => 'otras'];
		return ['partes' => $partes['plural'], 'los_partes' => 'los ' . $partes['plural'], 'el_parte' => 'el ' . $singular, 'una_parte' => 'un ' . $singular, 'una_misma_parte' => 'un mismo ' . $singular,
			'algunas_partes' => 'algunos ' . $partes['plural'], 'varias_partes' => 'varios ' . $partes['plural'], 'otras' => 'otros'];
	}

	private function Partes(string $clave): ?array
	{
		$items = [];
		foreach ($this->LugaresDeLasPartes() as $id => $parte)
		{
			$valor = $this->Ultimo($clave, $parte, self::MINIMO_EN_PARTES);
			if ($valor !== null)
				$items[] = ['id' => (string) $id, 'nombre' => $parte['nombre'], 'valor' => $valor, 'poblacion' => $parte['poblacion'][$this->lugares->AnioActual()]];
		}
		$esSensible = isset($this->definiciones->indicadores[$clave]['sensible']);
		if (count($items) < 3 || $esSensible)
			return null;
		usort($items, fn($una, $otra) => $otra['valor'] <=> $una['valor']);
		$maximo = $items[0]['valor'];
		$minimo = end($items)['valor'];
		$diferencia = $maximo - $minimo;
		$umbral = 8;
		if ($maximo < 20)
			$umbral = 4;
		$caso = 'parejo';
		if ($diferencia >= $umbral && $maximo >= 2.2 * $minimo)
			$caso = 'contraste_alto';
		elseif ($diferencia >= $umbral)
			$caso = 'contraste_medio';
		return [
			'caso' => $caso,
			'variables' => ['sujeto' => $this->Voz($clave)['sujeto']] + $this->VariablesDePartes(),
			'puntaje' => $diferencia / $umbral,
			'datos' => ['indicador' => $clave, 'anio' => $this->UltimoAnio($clave), 'items' => $items, 'tipo' => $this->delimitacion['partes']['tipo']],
		];
	}

	private function PoblacionPorPartes(): ?array
	{
		$total = $this->lugar['poblacion'][$this->lugares->AnioActual()];
		$items = [];
		foreach ($this->LugaresDeLasPartes() as $id => $parte)
		{
			$poblacion = $parte['poblacion'][$this->lugares->AnioActual()];
			$items[] = ['id' => (string) $id, 'nombre' => $parte['nombre'], 'valor' => 100 * $poblacion / $total, 'poblacion' => $poblacion];
		}
		if (count($items) < 2)
			return null;
		usort($items, fn($una, $otra) => $otra['valor'] <=> $una['valor']);
		$caso = self::Tramo($items[0]['valor'], [[50, 'repartida'], [85, 'mayoritaria'], [101, 'concentrada']]);
		return [
			'caso' => $caso,
			'variables' => $this->VariablesDePartes(),
			'puntaje' => 1,
			'datos' => ['indicador' => null, 'anio' => $this->lugares->AnioActual(), 'items' => $items, 'tipo' => $this->delimitacion['partes']['tipo']],
		];
	}

	// ---- Estrategias sobre la cantidad de población ------------------------------------------------------------

	/** Población de los censos con un territorio comparable: los radios asignados cubren una superficie similar. */
	public function PoblacionComparable(array $lugar): array
	{
		$serie = [];
		foreach ($lugar['poblacion'] as $anio => $poblacion)
		{
			// Sin registro de la superficie de ese censo no hay cómo saber si es comparable.
			$isComparable = isset($lugar['comparable'][$anio]) && $lugar['comparable'][$anio];
			if ($isComparable && $poblacion > 0)
				$serie[(string) $anio] = $poblacion;
		}
		return $serie;
	}

	/** «sinPares»: dice cuántas personas viven, sin ubicar al lugar entre los de su tipo. */
	private function Tamano(bool $sinPares): array
	{
		$poblacion = $this->lugar['poblacion'][$this->lugares->AnioActual()];
		$valores = $this->lugares->Distribucion($this->tipo, $this->lugar, 'poblacion', fn($par) => $par['poblacion'][$this->lugares->AnioActual()]);
		$cantidad = count($valores);
		$puesto = 1 + count(array_filter($valores, fn($otro) => $otro > $poblacion));
		$variables = $this->VariablesDePares();
		$esNacional = $this->definiciones->delimitaciones[$this->tipo]['ambito'] === 'pais';
		$parteDelPais = 100 * $poblacion / $this->lugares->Pais()['poblacion'][$this->lugares->AnioActual()];
		$caso = self::CasoDeTamano($puesto, $cantidad, $esNacional && $parteDelPais >= 4.5 && $puesto > 1);
		if ($sinPares)
			$caso = 'simple';
		$variables['escala'] = Language::Escala($poblacion);
		if ($caso === 'orden')
			$variables['orden_par'] = strtok($variables['articulo_par'], ' ') . ' ' . Language::Ordinal($puesto, $variables['genero']) . ' ' . $variables['par'];
		if ($caso === 'peso')
			$variables['parte_del_pais'] = 'a ' . Language::Proporcion($parteDelPais, 'personas')[0] . ' del país';
		return [
			'caso' => $caso, 'variables' => $variables, 'puntaje' => 1,
			'datos' => ['poblacion' => $poblacion, 'puesto' => $puesto, 'cantidad' => $cantidad, 'hogares' => $this->lugar['hogares'][$this->lugares->AnioActual()]],
		];
	}

	private static function CasoDeTamano(int $puesto, int $cantidad, bool $pesaEnElPais): string
	{
		if ($pesaEnElPais)
			return 'peso';
		if ($cantidad < 5)
			return 'simple';
		if ($puesto === 1)
			return 'primero';
		if ($puesto <= 5 && $cantidad >= 12)
			return 'orden';
		if ($puesto <= 0.25 * $cantidad)
			return 'alto';
		if ($puesto > 0.75 * $cantidad)
			return 'bajo';
		return 'medio';
	}

	private function Crecimiento(array $ficha): ?array
	{
		$serie = $this->PoblacionComparable($this->lugar);
		if (count($serie) < 2 || !isset($serie[$this->lugares->AnioActual()]))
			return null;
		$anios = array_map('strval', array_keys($serie));
		$razon = $serie[$this->lugares->AnioActual()] / $serie[$anios[0]];
		$caso = self::Tramo($razon, [[0.95, 'bajo'], [1.05, 'estable'], [1.2, 'crecio_poco'], [1.28, 'crecio'], [1.42, 'crecio_un_tercio'], [1.58, 'mitad_mas'], [1.8, 'mas_de_la_mitad'], [1.98, 'casi_duplico'], [2.12, 'duplico'], [3, 'mas_del_doble'], [INF, 'triplico']]);
		return [
			'caso' => $caso,
			'variables' => ['cantidad' => $ficha['voz_de_cantidad'], 'desde' => $anios[0], 'hasta' => $this->lugares->AnioActual()],
			'puntaje' => abs($razon - 1) * 3,
			'datos' => ['serie' => $serie, 'razon' => $razon, 'icono' => $ficha['icono']],
		];
	}

	private function Variacion(array $serie, string $desde): float
	{
		return 100 * ($serie[$this->lugares->AnioActual()] / $serie[$desde] - 1);
	}

	private function Ritmo(): ?array
	{
		$serie = $this->PoblacionComparable($this->lugar);
		if (count($serie) < 2 || !isset($serie[$this->lugares->AnioActual()]))
			return null;
		$desde = (string) array_key_first($serie);
		$propia = $this->Variacion($serie, $desde);
		if ($propia < 3)
			return null;
		$items = [['nombre' => $this->lugar['nombre'], 'ambito' => $this->delimitacion['voz']['lugar'], 'valor' => $propia]];
		foreach ($this->Referencias() as $referencia)
		{
			$otra = $this->PoblacionComparable($referencia['lugar']);
			if (!isset($otra[$desde]) || $this->Variacion($otra, $desde) < 1)
				return null;
			$items[] = ['nombre' => $referencia['nombre'], 'ambito' => $referencia['ambito'], 'valor' => $this->Variacion($otra, $desde)];
		}
		// El país no tiene contra quién compararse.
		if (count($items) < 2)
			return null;
		$diferencia = $propia - $items[1]['valor'];
		$caso = 'similar';
		if ($diferencia > 6)
			$caso = 'mayor';
		elseif ($diferencia < -6)
			$caso = 'menor';
		return [
			'caso' => $caso,
			'variables' => ['del_ambito_mayor' => $this->Referencias()[0]['del']],
			'puntaje' => abs($diferencia) / 10,
			'datos' => ['items' => $items, 'desde' => $desde],
		];
	}

	private function Etapas(): ?array
	{
		$momentos = $this->lugares->Censos();
		$serie = $this->PoblacionComparable($this->lugar);
		if (count($serie) < 3)
			return null;
		$anios = array_map('strval', array_keys($serie));
		$items = [];
		for ($posicion = 1; $posicion < count($anios); $posicion++)
		{
			[$desde, $hasta] = [$anios[$posicion - 1], $anios[$posicion]];
			$tasa = 100 * (($serie[$hasta] / $serie[$desde]) ** (1 / ($momentos[$hasta] - $momentos[$desde])) - 1);
			if ($tasa < 0.05)
				return null;
			$items[] = ['desde' => $desde, 'hasta' => $hasta, 'valor' => $tasa];
		}
		$ordenados = $items;
		usort($ordenados, fn($uno, $otro) => $otro['valor'] <=> $uno['valor']);
		if ($ordenados[0]['valor'] < 0.8 || $ordenados[0]['valor'] < 1.25 * $ordenados[1]['valor'])
			return null;
		return [
			'caso' => 'unico',
			'variables' => ['desde' => $ordenados[0]['desde'], 'hasta' => $ordenados[0]['hasta']],
			'puntaje' => 1,
			'datos' => ['items' => $items, 'mayor' => $ordenados[0]['desde']],
		];
	}

	// ---- Establecimientos --------------------------------------------------------------------------------------

	private function Establecimientos(array $ficha): ?array
	{
		$conteos = [];
		foreach ($ficha['conjunto'] as $conjunto)
		{
			if (isset($this->lugar['conteos'][$conjunto]))
				$conteos[$conjunto] = $this->lugar['conteos'][$conjunto];
		}
		$total = array_sum($conteos);
		if ($total === 0)
			return null;
		$presentes = count(array_filter($conteos));
		$caso = self::Tramo($total, [[1, 'una'], [19, 'pocas'], [199, 'decenas'], [1999, 'centenares'], [INF, 'miles']]);
		if (isset($ficha['voz']['incompleto']))
		{
			if ($presentes < 2)
				return null;
			$caso = 'incompleto';
			if ($presentes === count($conteos))
				$caso = 'completo';
			elseif (isset($ficha['voz']['sin_superior'], $conteos['superior']) && $conteos['superior'] === 0 && $presentes === count($conteos) - 1)
				$caso = 'sin_superior';
		}
		return ['caso' => $caso, 'variables' => [], 'puntaje' => 1, 'datos' => ['conteos' => $conteos, 'total' => $total, 'anio' => $this->lugares->AnioDeConjunto($ficha['conjunto'][0]), 'icono' => $ficha['icono']]];
	}
}
