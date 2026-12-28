<?php

namespace helena\services\content\videographies;

/** Traduce el resultado de una estrategia a los bloques, el mapa y los datos gráficos que entiende el cliente. */
class Visuals
{
	private const COLORES = ['a0', 'amarillo', 'a1', 'a2', 'celeste', 'blanco'];
	private const BORDE_DERECHO = 1030;
	private const ANCHO_DEL_PANEL = 470;
	private const PUNTOS_MAXIMOS = 1200;
	private const LARGO_DE_ROTULO = 22;
	/** Con espacio duro: el signo no debe pasar solo al renglón siguiente. */
	private const SIGNO_DE_PORCENTAJE = "\u{00A0}%";
	private const PISO_CON_NOTA = 1110;
	private const ROTULOS_DE_CONJUNTOS = [
		'primarias' => ['primarias', 'pencil'], 'secundarias' => ['secundarias', 'book-open'], 'inicial' => ['jardines', 'blocks'], 'superior' => ['de nivel superior', 'graduation-cap'],
		'salud_internacion' => ['con internación', 'bed'], 'salud_publica' => ['centros de salud públicos', 'stethoscope'], 'farmacias' => ['farmacias', 'pill'],
		'bibliotecas' => ['bibliotecas', 'library'], 'museos' => ['museos', 'landmark'], 'teatros' => ['salas de teatro', 'drama'], 'cines' => ['salas de cine', 'film'],
		'organizaciones' => ['organizaciones culturales', 'users'], 'fiestas' => ['fiestas y festivales', 'party-popper'], 'deportes' => ['clubes, gimnasios y otros', 'volleyball'],
	];
	private const ROTULOS_DE_UNO = [
		'primarias' => 'primaria', 'secundarias' => 'secundaria', 'inicial' => 'jardín', 'salud_publica' => 'centro de salud público', 'farmacias' => 'farmacia',
		'bibliotecas' => 'biblioteca', 'museos' => 'museo', 'teatros' => 'sala de teatro', 'cines' => 'sala de cine', 'organizaciones' => 'organización cultural',
		'fiestas' => 'fiesta o festival', 'deportes' => 'club, gimnasio u otro',
	];
	private const NOMBRES_DE_MESES = ['1' => ['Enero', 'sun'], '4' => ['Abril', 'leaf'], '7' => ['Julio', 'snowflake'], '10' => ['Octubre', 'flower-2']];

	private Definitions $definiciones;
	private Places $lugares;
	private Choices $elecciones;
	private string $tipo;
	private array $lugar;
	private array $usados = [];
	public array $graficos = ['partes' => [], 'capas' => []];

	public function __construct(Definitions $definiciones, Places $lugares, Choices $elecciones, string $tipo, array $lugar)
	{
		$this->definiciones = $definiciones;
		$this->lugares = $lugares;
		$this->elecciones = $elecciones;
		$this->tipo = $tipo;
		$this->lugar = $lugar;
	}

	/** Devuelve ['recurso' => nombre, 'bloques' => [...], 'mapa' => ...|null]. */
	public function Resolver(string $referencia, array $ficha, array $hechos): array
	{
		if (isset($ficha['recurso']))
			$recurso = $ficha['recurso'];
		else
			$recurso = $this->Sortear($referencia, $this->definiciones->estrategias[$ficha['estrategia']]['necesidad'], $hechos['datos']);
		$metodo = str_replace('_', '', ucwords($recurso, '_'));
		$escena = $this->$metodo($hechos['datos'], $hechos['caso']);
		return ['recurso' => $recurso] + $escena + ['mapa' => null];
	}

	private function Sortear(string $referencia, string $necesidad, array $datos): string
	{
		$posibles = array_filter($this->definiciones->recursos[$necesidad], fn($recurso) => $this->Cumple($recurso, $datos));
		if (isset($datos['suma']) && !$datos['suma'])
			$posibles = array_filter($posibles, fn($recurso) => $recurso['recurso'] === 'barras');
		$sinUsar = array_filter($posibles, fn($recurso) => !in_array($recurso['bloque'], $this->usados, true));
		$sorteables = $posibles;
		if (count($sinUsar) > 0)
			$sorteables = $sinUsar;
		$elegido = $this->elecciones->ElegirPorPeso('gráfico de ' . $referencia, array_values($sorteables), 'recurso', $posibles);
		$this->usados[] = $elegido['bloque'];
		return $necesidad . '_' . $elegido['recurso'];
	}

	private function Cumple(array $recurso, array $datos): bool
	{
		if (!isset($recurso['requiere']))
			return true;
		$requiere = $recurso['requiere'];
		if (isset($requiere['censos']) && count($datos['serie']) < $requiere['censos'])
			return false;
		if (isset($requiere['partes_minimas']) && count($datos['items']) < $requiere['partes_minimas'])
			return false;
		if (isset($requiere['razon_minima']) && $datos['razon'] < $requiere['razon_minima'])
			return false;
		return true;
	}

	// ---- Textos de pantalla ------------------------------------------------------------------------------------

	private static function Porcentaje(float $valor): string
	{
		return Language::Numero($valor, 1) . self::SIGNO_DE_PORCENTAJE;
	}

	private function Indicador(string $clave): array
	{
		return $this->definiciones->indicadores[$clave];
	}

	private function Corto(string $clave): string
	{
		$indicador = $this->Indicador($clave);
		if (isset($indicador['corto']))
			return $indicador['corto'];
		return $indicador['nombre'];
	}

	private function NombreYBase(string $clave, string $anio): string
	{
		$indicador = $this->Indicador($clave);
		return $indicador['nombre'] . ', ' . $anio . '. Porcentaje de ' . $indicador['base'] . '.';
	}

	private static function CantidadYBase(array $datos, string $unidad): string
	{
		return Language::Numero($datos['cantidad']) . ' de ' . Language::Numero($datos['base']) . ' ' . $unidad;
	}

	// ---- Proporción --------------------------------------------------------------------------------------------

	private function ProporcionSiluetas(array $datos): array
	{
		$indicador = $this->Indicador($datos['indicador']);
		return ['bloques' => [['tipo' => 'repetidas', 'silueta' => $indicador['silueta'], 'pintadas' => round($datos['valor'] / 10, 2), 'texto' => self::Porcentaje($datos['valor']),
			'rotulo' => $indicador['nombre'], 'base' => self::CantidadYBase($datos, $indicador['unidad']), 'color' => 'a0', 'y' => 460]]];
	}

	private function ProporcionCienCasillas(array $datos): array
	{
		$indicador = $this->Indicador($datos['indicador']);
		return ['bloques' => [['tipo' => 'cien', 'valor' => round($datos['valor'], 1), 'texto' => self::Porcentaje($datos['valor']), 'rotulo' => $indicador['nombre'],
			'base' => self::CantidadYBase($datos, $indicador['unidad'])]]];
	}

	private function ProporcionAnillo(array $datos): array
	{
		$indicador = $this->Indicador($datos['indicador']);
		return ['bloques' => [['tipo' => 'anillo', 'centro' => self::Porcentaje($datos['valor']), 'rotulo' => 'en ' . $datos['anio'], 'y' => 760, 'items' => [
			['rotulo' => $indicador['nombre'], 'valor' => $datos['valor'], 'texto' => '', 'color' => 'a0'],
			['rotulo' => 'Resto', 'valor' => 100 - $datos['valor'], 'texto' => '', 'color' => 'gris'],
		], 'nota' => self::CantidadYBase($datos, $indicador['unidad'])]]];
	}

	private function ProporcionCifra(array $datos): array
	{
		$indicador = $this->Indicador($datos['indicador']);
		return ['bloques' => [['tipo' => 'cifra', 'icono' => $indicador['icono'], 'valor' => round($datos['valor'], 1), 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'cuerpo' => 210,
			'rotulo' => $this->Corto($datos['indicador']), 'base' => self::CantidadYBase($datos, $indicador['unidad']), 'y' => 470]]];
	}

	private function Piramide(array $datos): array
	{
		$rotulos = ['70a' => '70 y más', '55a69' => '55 a 69', '30a54' => '30 a 54', '18a29' => '18 a 29', '6a17' => '6 a 17', '0a5' => '0 a 5'];
		$grupos = [];
		foreach ($rotulos as $grupo => $rotulo)
			$grupos[] = ['rotulo' => $rotulo, 'varones' => $this->lugar['edades']['v_' . $grupo], 'mujeres' => $this->lugar['edades']['m_' . $grupo]];
		$nota = 'De 70 años y más: ' . self::Porcentaje($datos['valor']) . ' de mujeres (' . self::CantidadYBase($datos, 'personas') . ')';
		return ['bloques' => [['tipo' => 'piramide', 'grupos' => $grupos, 'nota' => $nota]]];
	}

	// ---- Evolución de una proporción ---------------------------------------------------------------------------

	private function EvolucionDeProporcionLinea(array $datos): array
	{
		$puntos = [];
		foreach ($datos['serie'] as $anio => $valor)
			$puntos[] = [(int) $anio, round($valor[0], 1)];
		return ['bloques' => [['tipo' => 'linea', 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'series' => [['nombre' => $this->Corto($datos['indicador']), 'color' => 'a0', 'puntos' => $puntos]],
			'piso' => self::PISO_CON_NOTA, 'nota' => $this->NotaDeSerie($datos)]]];
	}

	private function EvolucionDeProporcionColumnas(array $datos): array
	{
		$items = [];
		$ultimo = array_key_last($datos['serie']);
		foreach ($datos['serie'] as $anio => $valor)
		{
			$color = 'a0';
			if ($anio === $ultimo)
				$color = 'amarillo';
			$items[] = ['rotulo' => (string) $anio, 'valor' => round($valor[0], 1), 'color' => $color];
		}
		return ['bloques' => [['tipo' => 'columnas', 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'cuerpo' => 54, 'items' => $items, 'piso' => self::PISO_CON_NOTA, 'nota' => $this->NotaDeSerie($datos)]]];
	}

	private function NotaDeSerie(array $datos): string
	{
		$indicador = $this->Indicador($datos['indicador']);
		return $indicador['nombre'] . '. Porcentaje de ' . $indicador['base'] . '.';
	}

	private function EvolucionDeProporcionAntesYDespues(array $datos): array
	{
		$indicador = $this->Indicador($datos['indicador']);
		$desde = array_key_first($datos['serie']);
		$hasta = array_key_last($datos['serie']);
		return ['bloques' => [['tipo' => 'antes_y_despues', 'icono' => $indicador['icono'],
			'antes' => ['anio' => (string) $desde, 'texto' => self::Porcentaje($datos['serie'][$desde][0])],
			'despues' => ['anio' => (string) $hasta, 'texto' => self::Porcentaje($datos['serie'][$hasta][0])],
			'rotulo' => $indicador['nombre'], 'base' => self::CantidadYBase(['cantidad' => $datos['serie'][$hasta][1], 'base' => $datos['serie'][$hasta][2]], $indicador['unidad']) . ', en ' . $hasta]]];
	}

	// ---- Evolución de una cantidad -----------------------------------------------------------------------------

	private function EvolucionDeCantidadColumnas(array $datos): array
	{
		$items = [];
		$ultimo = array_key_last($datos['serie']);
		foreach ($datos['serie'] as $anio => $valor)
		{
			$color = 'a0';
			if ($anio === $ultimo)
				$color = 'amarillo';
			$items[] = ['rotulo' => (string) $anio, 'valor' => $valor, 'color' => $color];
		}
		$cuerpo = 50;
		if (max($datos['serie']) >= 1000000)
			$cuerpo = 40;
		return ['bloques' => [['tipo' => 'columnas', 'items' => $items, 'cuerpo' => $cuerpo, 'nota' => 'Habitantes en viviendas particulares']]];
	}

	private function EvolucionDeCantidadLinea(array $datos): array
	{
		$puntos = [];
		foreach ($datos['serie'] as $anio => $valor)
			$puntos[] = [(int) $anio, $valor];
		return ['bloques' => [['tipo' => 'linea', 'series' => [['nombre' => 'Población', 'color' => 'a0', 'puntos' => $puntos]], 'nota' => 'Habitantes en viviendas particulares']]];
	}

	private function EvolucionDeCantidadAntesYDespues(array $datos): array
	{
		$desde = array_key_first($datos['serie']);
		$cuerpo = 104;
		if ($datos['serie'][$this->lugares->AnioActual()] >= 100000)
			$cuerpo = 88;
		if ($datos['serie'][$this->lugares->AnioActual()] >= 1000000)
			$cuerpo = 74;
		return ['bloques' => [['tipo' => 'antes_y_despues', 'icono' => $datos['icono'],
			'antes' => ['anio' => (string) $desde, 'texto' => Language::Numero($datos['serie'][$desde]), 'cuerpo' => $cuerpo],
			'despues' => ['anio' => $this->lugares->AnioActual(), 'texto' => Language::Numero($datos['serie'][$this->lugares->AnioActual()]), 'cuerpo' => $cuerpo],
			'rotulo' => 'habitantes', 'base' => 'En viviendas particulares']]];
	}

	private function EvolucionDeCantidadSuperficies(array $datos): array
	{
		$desde = array_key_first($datos['serie']);
		return ['bloques' => [['tipo' => 'superficies', 'y' => 480, 'alto' => 480, 'items' => [
			['rotulo' => (string) $desde, 'valor' => $datos['serie'][$desde], 'texto' => Language::Numero($datos['serie'][$desde]), 'icono' => 'users', 'color' => 'a0'],
			['rotulo' => $this->lugares->AnioActual(), 'valor' => $datos['serie'][$this->lugares->AnioActual()], 'texto' => Language::Numero($datos['serie'][$this->lugares->AnioActual()]), 'icono' => 'users', 'color' => 'a1'],
		], 'nota' => 'Habitantes en viviendas particulares']]];
	}

	private function EtapasColumnas(array $datos): array
	{
		$items = [];
		foreach ($datos['items'] as $item)
		{
			$color = 'a0';
			if ($item['desde'] === $datos['mayor'])
				$color = 'amarillo';
			$items[] = ['rotulo' => $item['desde'] . ' a ' . $item['hasta'], 'valor' => round($item['valor'], 2), 'color' => $color];
		}
		return ['bloques' => [['tipo' => 'columnas', 'decimales' => 2, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'cuerpo' => 58, 'items' => $items, 'nota' => 'Crecimiento medio anual de la población']]];
	}

	// ---- Comparación -------------------------------------------------------------------------------------------

	/** Un nombre que no entra se reemplaza por su ámbito («La cuenca»), y uno repetido lo aclara («Salta (provincia)»). */
	private static function RotulosDeLugares(array $items): array
	{
		$rotulos = [];
		foreach ($items as $item)
		{
			$rotulo = $item['nombre'];
			if (in_array($rotulo, $rotulos, true))
				$rotulo .= ' (' . preg_replace('/^(el|la) /u', '', $item['ambito']) . ')';
			if (mb_strlen($rotulo) > self::LARGO_DE_ROTULO)
				$rotulo = Language::ConMayuscula($item['ambito']);
			$rotulos[] = $rotulo;
		}
		return $rotulos;
	}

	private function DatosDeComparacion(array $datos): array
	{
		$rotulos = self::RotulosDeLugares($datos['items']);
		$items = [];
		foreach ($datos['items'] as $posicion => $item)
			$items[] = ['rotulo' => $rotulos[$posicion], 'valor' => round($item['valor'], 1), 'color' => ['amarillo', 'a0', 'a1'][$posicion]];
		if (isset($datos['indicador']))
			$nota = $this->NombreYBase($datos['indicador'], $datos['anio']);
		else
			$nota = 'Crecimiento de la población entre ' . $datos['desde'] . ' y ' . $this->lugares->AnioActual();
		$valores = array_column($items, 'valor');
		$maximo = max($valores) * 1.25;
		if (isset($datos['indicador']) && max($valores) > 45)
			$maximo = 100;
		return [$items, $nota, $maximo];
	}

	private function ComparacionRegla(array $datos): array
	{
		[$items, $nota, $maximo] = $this->DatosDeComparacion($datos);
		return ['bloques' => [['tipo' => 'regla', 'maximo' => $maximo, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'decimales' => 1, 'items' => $items, 'nota' => $nota]]];
	}

	private function ComparacionBarras(array $datos): array
	{
		[$items, $nota, $maximo] = $this->DatosDeComparacion($datos);
		return ['bloques' => [['tipo' => 'barras', 'maximo' => $maximo, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'decimales' => 1, 'items' => $items, 'y' => 520, 'separacion' => 215, 'nota' => $nota]]];
	}

	private function ComparacionColumnas(array $datos): array
	{
		[$items, $nota] = $this->DatosDeComparacion($datos);
		return ['bloques' => [['tipo' => 'columnas', 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'decimales' => 1, 'cuerpo' => 60, 'alto' => 500, 'piso' => 1120, 'items' => $items, 'nota' => $nota]]];
	}

	// ---- Posición entre pares ----------------------------------------------------------------------------------

	private function PosicionNubeDePares(array $datos): array
	{
		$valores = $datos['valores'];
		$muestra = $valores;
		if (count($valores) > 260)
			$muestra = array_map(fn($posicion) => $valores[(int) floor($posicion * count($valores) / 260)], range(0, 259));
		$minimo = 5 * floor(min($valores) / 5);
		$maximo = min(5 * ceil(max($valores) / 5), 100);
		$definicion = $this->definiciones->Delimitacion($this->tipo, $this->lugar['provincia']);
		$indicador = $this->Indicador($datos['indicador']);
		return ['bloques' => [['tipo' => 'posicion', 'valores' => array_map(fn($valor) => round($valor, 1), $muestra), 'propio' => round($datos['valor'], 1),
			'texto' => self::Porcentaje($datos['valor']), 'nombre' => $this->lugar['nombre'], 'minimo' => $minimo, 'maximo' => $maximo,
			'textoMinimo' => $minimo . self::SIGNO_DE_PORCENTAJE, 'textoMaximo' => $maximo . self::SIGNO_DE_PORCENTAJE,
			'referencia' => ['valor' => round($datos['referencia']['valor'], 1), 'texto' => $datos['referencia']['nombre'] . ': ' . self::Porcentaje($datos['referencia']['valor'])],
			'rotulo' => $indicador['nombre'] . ', ' . $datos['anio'] . '. Cada punto representa ' . $this->UnPar($definicion) . '.']]];
	}

	private function UnPar(array $definicion): string
	{
		$singular = Language::Singular($definicion['voz']['pares']);
		if ($definicion['genero'] === 'f')
			return 'una ' . $singular;
		return 'un ' . $singular;
	}

	// ---- Dos indicadores ---------------------------------------------------------------------------------------

	private function CruceDosLineas(array $datos): array
	{
		$series = [];
		foreach ([['uno', 'indicador', 'a0'], ['dos', 'indicador_dos', 'amarillo']] as [$serie, $clave, $color])
		{
			$puntos = [];
			foreach ($datos['anios'] as $anio)
				$puntos[] = [(int) $anio, round($datos[$serie][$anio][0], 1)];
			$series[] = ['nombre' => $this->Corto($datos[$clave]), 'color' => $color, 'puntos' => $puntos];
		}
		$base = $this->Indicador($datos['indicador'])['base'];
		return ['bloques' => [['tipo' => 'linea', 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'series' => $series, 'nota' => 'Porcentaje sobre el total de ' . $base]]];
	}

	// ---- Composición -------------------------------------------------------------------------------------------

	private function ItemsDeComposicion(array $datos): array
	{
		$items = [];
		foreach ($datos['items'] as $posicion => $item)
		{
			$items[] = ['rotulo' => $this->Corto($item['clave']), 'valor' => round($item['valor'], 1), 'texto' => self::Porcentaje($item['valor']),
				'color' => self::COLORES[$posicion], 'icono' => $this->Indicador($item['clave'])['icono']];
		}
		return $items;
	}

	private function NotaDeComposicion(array $datos): string
	{
		$base = $this->Indicador($datos['items'][0]['clave'])['base'];
		return 'Porcentaje sobre ' . Language::Numero($datos['items'][0]['base']) . ' ' . $base . ', ' . $datos['anio'];
	}

	private function ComposicionColumnaApilada(array $datos): array
	{
		return ['bloques' => [['tipo' => 'apilada', 'items' => $this->ItemsDeComposicion($datos), 'nota' => $this->NotaDeComposicion($datos)]]];
	}

	private function ComposicionAnillo(array $datos): array
	{
		$items = $this->ItemsDeComposicion($datos);
		$mayor = $items[0];
		foreach ($items as $item)
		{
			if ($item['valor'] > $mayor['valor'])
				$mayor = $item;
		}
		$radio = 205;
		if (count($items) > 4)
			$radio = 175;
		return ['bloques' => [['tipo' => 'anillo', 'y' => 455 + $radio, 'radio' => $radio, 'grosor' => 76, 'centro' => round($mayor['valor']) . self::SIGNO_DE_PORCENTAJE, 'rotulo' => mb_strtolower($mayor['rotulo']), 'items' => $items,
			'nota' => $this->NotaDeComposicion($datos)]]];
	}

	private function ComposicionBarras(array $datos): array
	{
		$items = $this->ItemsDeComposicion($datos);
		$separacion = min(168, 780 / count($items));
		$maximo = 100;
		if ($datos['suma'])
			$maximo = max(array_column($items, 'valor')) * 1.1;
		$y = 460;
		if (count($items) <= 3)
			[$y, $separacion] = [540, 200];
		return ['bloques' => [['tipo' => 'barras', 'items' => $items, 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'maximo' => min($maximo, 100), 'y' => $y, 'separacion' => $separacion, 'nota' => $this->NotaDeComposicion($datos)]]];
	}

	// ---- Partes del lugar --------------------------------------------------------------------------------------

	private function PartesMapaDePartes(array $datos): array
	{
		$items = $datos['items'];
		$valores = array_column($items, 'valor');
		$minimo = min($valores);
		$recorrido = max(max($valores) - $minimo, 0.1);
		$partes = [];
		foreach ($items as $item)
		{
			$clave = $datos['tipo'] . '_' . $item['id'];
			$this->graficos['partes'][$clave] = $this->lugares->Geometria($datos['tipo'], $item['id'])['anillos'];
			$intensidad = ($item['valor'] - $minimo) / $recorrido;
			if ($datos['indicador'] === null)
				$intensidad = sqrt($intensidad);
			$partes[] = ['clave' => $clave, 'color' => 'a0', 'intensidad' => round(0.12 + 0.88 * $intensidad, 2)];
		}
		$rotulos = [];
		foreach ($this->PartesParaRotular($datos) as $posicion => $item)
			$rotulos[] = ['clave' => $datos['tipo'] . '_' . $item['id'], 'nombre' => $item['nombre'], 'texto' => self::Porcentaje($item['valor']), 'color' => ['amarillo', 'a0', 'a1'][$posicion]];
		$nota = 'Porcentaje de la población, ' . $this->lugares->AnioActual();
		if ($datos['indicador'] !== null)
			$nota = $this->Indicador($datos['indicador'])['nombre'] . ', ' . $datos['anio'];
		return [
			'bloques' => [['tipo' => 'rotulos_del_mapa', 'vista' => 'lugar', 'items' => $rotulos], ['tipo' => 'texto', 'texto' => $nota, 'y' => 1290, 'cuerpo' => 38, 'peso' => 400]],
			'mapa' => ['vista' => 'lugar', 'lugar' => 'contorno', 'partes' => $partes],
		];
	}

	/** Se rotulan la más alta, la más baja y la más poblada; en la distribución de población, las tres mayores. */
	private function PartesParaRotular(array $datos): array
	{
		$items = $datos['items'];
		if ($datos['indicador'] === null)
			return array_slice($items, 0, 3);
		$elegidos = [$items[0], end($items)];
		usort($items, fn($una, $otra) => $otra['poblacion'] <=> $una['poblacion']);
		if (!in_array($items[0]['id'], array_column($elegidos, 'id'), true))
			$elegidos[] = $items[0];
		return $elegidos;
	}

	private function PartesBarras(array $datos): array
	{
		$items = $datos['items'];
		usort($items, fn($una, $otra) => $otra['poblacion'] <=> $una['poblacion']);
		$principales = array_slice($items, 0, 5);
		usort($principales, fn($una, $otra) => $otra['valor'] <=> $una['valor']);
		$barras = array_map(fn($item) => ['rotulo' => $item['nombre'], 'valor' => round($item['valor'], 1), 'color' => 'a0'], $principales);
		$barras[0]['color'] = 'amarillo';
		$plural = $this->definiciones->Delimitacion($this->tipo, $this->lugar['provincia'])['partes']['plural'];
		$nota = 'Porcentaje de la población, ' . $this->lugares->AnioActual();
		if ($datos['indicador'] !== null)
			$nota = $this->Indicador($datos['indicador'])['nombre'] . ', ' . $datos['anio'];
		if (count($items) > 5)
			$nota .= '. Las cinco ' . $plural . ' con más habitantes.';
		if (count($items) > 5 && $this->definiciones->Delimitacion($this->tipo, $this->lugar['provincia'])['partes']['genero'] === 'm')
			$nota = str_replace('Las cinco', 'Los cinco', $nota);
		return ['bloques' => [['tipo' => 'barras', 'items' => $barras, 'decimales' => 1, 'sufijo' => self::SIGNO_DE_PORCENTAJE, 'maximo' => min(max(array_column($barras, 'valor')) * 1.15, 100), 'y' => 460, 'separacion' => 158, 'nota' => $nota]]];
	}

	// ---- El lugar en el mapa -----------------------------------------------------------------------------------

	/** Vista desde la que se reconoce dónde está el lugar: su ciudad, su provincia o el país. */
	public function VistaDeContexto(string $sufijo): array
	{
		$ambito = $this->definiciones->delimitaciones[$this->tipo]['ambito'];
		$mapa = ['vista' => 'marco' . $sufijo, 'lugar' => 'relleno'];
		if ($ambito === 'pais')
			$mapa['vista'] = 'pais' . $sufijo;
		else
			$mapa['pulso'] = $this->lugar['superficie'] < 0.03 * $this->SuperficieDelMarco();
		if ($ambito !== 'localidad')
			$mapa['provincias_destacadas'] = $this->lugar['provincias'];
		if ($this->tipo === 'aglomerados')
			$mapa['pulso'] = true;
		return $mapa;
	}

	private function SuperficieDelMarco(): float
	{
		if ($this->definiciones->delimitaciones[$this->tipo]['ambito'] === 'localidad')
			return $this->lugares->CiudadDe($this->lugar)[1]['superficie'];
		return $this->lugares->Provincia($this->lugar['provincia'])['superficie'];
	}

	private function TamanoMapaYFicha(array $datos): array
	{
		// Una cifra de millones no entra en el ancho habitual del panel; más ancho, taparía el litoral, y por eso baja.
		$ancho = max(self::ANCHO_DEL_PANEL, 60 * mb_strlen(Language::Numero($datos['poblacion'])) + 64);
		$altura = 560;
		if ($ancho > self::ANCHO_DEL_PANEL)
			$altura = 830;
		return [
			'bloques' => [['tipo' => 'ficha', 'icono' => 'users', 'valor' => $datos['poblacion'], 'rotulo' => 'habitantes', 'ancho' => $ancho, 'x' => self::BORDE_DERECHO - $ancho, 'base' => 'En ' . Language::Numero($datos['hogares']) . ' hogares. Censo ' . $this->lugares->AnioActual() . ', viviendas particulares.',
				'y' => $altura]],
			'mapa' => $this->VistaDeContexto('_izquierda'),
		];
	}

	private function MapaYSuperficie(array $datos): array
	{
		$decimales = 0;
		if ($datos['superficie'] < 10)
			$decimales = 1;
		return [
			'bloques' => [['tipo' => 'ficha', 'icono' => 'map', 'valor' => round($datos['superficie'], $decimales), 'decimales' => $decimales, 'rotulo' => 'kilómetros cuadrados', 'x' => 560, 'y' => 600, 'ancho' => 470, 'color' => 'a1']],
			'mapa' => $this->VistaDeContexto('_izquierda'),
		];
	}

	private function Puntos(array $conteos): array
	{
		$capas = [];
		$disponibles = $this->lugares->Geometria($this->tipo, (string) $this->lugar['id'])['puntos'];
		$total = array_sum($conteos);
		$radio = Strategies::Tramo($total, [[30, '13'], [120, '10'], [400, '7'], [INF, '4.5']]);
		foreach (array_keys(array_filter($conteos)) as $posicion => $conjunto)
		{
			$puntos = $disponibles[$conjunto];
			$cupo = (int) ceil(self::PUNTOS_MAXIMOS * count($puntos) / max($total, self::PUNTOS_MAXIMOS));
			$this->graficos['capas'][$conjunto] = array_slice($puntos, 0, $cupo);
			$capas[] = ['capa' => $conjunto, 'color' => ['amarillo', 'a0', 'a1', 'a2', 'celeste'][$posicion], 'radio' => (float) $radio];
		}
		return $capas;
	}

	private static function RotuloDeConjunto(string $conjunto, int $cantidad): string
	{
		if ($cantidad === 1 && isset(self::ROTULOS_DE_UNO[$conjunto]))
			return self::ROTULOS_DE_UNO[$conjunto];
		return self::ROTULOS_DE_CONJUNTOS[$conjunto][0];
	}

	private function EstablecimientosPuntosEnElMapa(array $datos): array
	{
		$barras = [];
		foreach (array_filter($datos['conteos']) as $conjunto => $cantidad)
			$barras[] = ['rotulo' => Language::ConMayuscula(self::ROTULOS_DE_CONJUNTOS[$conjunto][0]), 'valor' => $cantidad, 'texto' => Language::Numero($cantidad)];
		$rotulo = 'establecimientos';
		if ($datos['total'] === 1)
			$rotulo = 'establecimiento';
		if (count($datos['conteos']) === 1)
		{
			$rotulo = self::RotuloDeConjunto(array_key_first($datos['conteos']), $datos['total']);
			$barras = [];
		}
		return [
			'bloques' => [['tipo' => 'ficha', 'icono' => $datos['icono'], 'valor' => $datos['total'], 'rotulo' => $rotulo, 'barras' => $barras, 'x' => 570, 'y' => 520, 'ancho' => 460, 'color' => 'amarillo']],
			'mapa' => ['vista' => 'lugar_izquierda', 'lugar' => 'tenue', 'puntos' => $this->Puntos($datos['conteos'])],
		];
	}

	private function Grilla(array $datos): array
	{
		$items = [];
		foreach (array_keys(array_filter($datos['conteos'])) as $posicion => $conjunto)
		{
			$cantidad = $datos['conteos'][$conjunto];
			$items[] = ['icono' => self::ROTULOS_DE_CONJUNTOS[$conjunto][1], 'valor' => $cantidad, 'rotulo' => self::RotuloDeConjunto($conjunto, $cantidad), 'color' => self::COLORES[$posicion]];
		}
		return ['bloques' => [['tipo' => 'grilla', 'items' => $items, 'nota' => 'Establecimientos registrados, ' . $datos['anio']]]];
	}

	// ---- Medidas -----------------------------------------------------------------------------------------------

	private function MedidaCifra(array $datos): array
	{
		if (isset($datos['serie']))
			return $this->TamanoDelHogar($datos);
		$decimales = 0;
		if ($datos['valor'] < 10)
			$decimales = 1;
		return ['bloques' => [['tipo' => 'cifra', 'icono' => $datos['icono'], 'valor' => round($datos['valor'], $decimales), 'decimales' => $decimales, 'rotulo' => 'habitantes por km²', 'cuerpo' => 210,
			'base' => Language::Numero($this->lugar['poblacion'][$this->lugares->AnioActual()]) . ' habitantes en ' . Language::Numero($this->lugar['superficie'], min($decimales + 1, 1)) . ' km²', 'y' => 470]]];
	}

	private function TamanoDelHogar(array $datos): array
	{
		$desde = array_key_first($datos['serie']);
		return ['bloques' => [['tipo' => 'antes_y_despues', 'icono' => $datos['icono'],
			'antes' => ['anio' => (string) $desde, 'texto' => Language::Numero($datos['serie'][$desde], 1), 'cuerpo' => 150],
			'despues' => ['anio' => $this->lugares->AnioActual(), 'texto' => Language::Numero($datos['serie'][$this->lugares->AnioActual()], 1), 'cuerpo' => 150],
			'rotulo' => 'personas por hogar, en promedio']]];
	}

	private function Altura(array $datos): array
	{
		return ['bloques' => [['tipo' => 'altura', 'texto' => Language::Numero($datos['altitud']) . ' m', 'rotulo' => 'de altitud media', 'relieve' => $datos['relieve'], 'nota' => 'Modelo digital de elevaciones, ' . $this->lugares->FuenteFisica('altitud')]]];
	}

	private function ColumnasDeAltura(array $datos): array
	{
		return ['bloques' => [['tipo' => 'columnas', 'sufijo' => ' m', 'items' => [
			['rotulo' => 'Punto más bajo', 'valor' => round(max($datos['minima'], 0)), 'color' => 'a1'],
			['rotulo' => 'Punto más alto', 'valor' => round($datos['maxima']), 'color' => 'amarillo', 'icono' => 'mountain'],
		], 'nota' => 'Metros sobre el nivel del mar']]];
	}

	private function Estaciones(array $datos): array
	{
		$items = [];
		foreach (self::NOMBRES_DE_MESES as $mes => [$nombre, $icono])
		{
			$items[] = ['mes' => $nombre, 'icono' => $icono, 'lluvia' => max($datos['lluvias'][$mes], 1), 'textoLluvia' => Language::Numero($datos['lluvias'][$mes]) . ' mm',
				'textoTemperatura' => Language::Numero($datos['temperaturas'][$mes]) . ' °C'];
		}
		return ['bloques' => [['tipo' => 'estaciones', 'items' => $items, 'nota' => 'Lluvia del mes y temperatura media']]];
	}

	private function Lluvia(array $datos): array
	{
		if ($this->definiciones->delimitaciones[$this->tipo]['ambito'] === 'pais')
			return ['bloques' => [['tipo' => 'cifra', 'icono' => 'cloud-rain', 'valor' => round($datos['valor']), 'sufijo' => ' mm', 'rotulo' => 'de lluvia por año', 'cuerpo' => 200, 'y' => 470]]];

		$provincia = $this->lugares->Provincia($this->lugar['provincia']);
		$voz = $this->definiciones->Delimitacion($this->tipo, $this->lugar['provincia'])['voz'];
		$rotulos = self::RotulosDeLugares([['nombre' => $this->lugar['nombre'], 'ambito' => $voz['lugar']], ['nombre' => $provincia['nombre'], 'ambito' => 'la provincia']]);
		$items = [['nombre' => $rotulos[0], 'valor' => max(round($datos['valor']), 1), 'texto' => Language::Numero($datos['valor']) . ' mm', 'color' => 'a0']];
		$items[] = ['nombre' => $rotulos[1], 'valor' => max(round($provincia['clima']['lluvia_anual']), 1), 'texto' => Language::Numero($provincia['clima']['lluvia_anual']) . ' mm', 'color' => 'a1'];
		return ['bloques' => [['tipo' => 'lluvia', 'items' => $items, 'alto' => 540], ['tipo' => 'texto', 'texto' => 'Lluvia media de un año', 'y' => 1320, 'cuerpo' => 38, 'peso' => 400]]];
	}

	private function Termometros(array $datos): array
	{
		return ['bloques' => [['tipo' => 'termometros', 'alto' => 540, 'items' => [
			['nombre' => 'Enero', 'valor' => round($datos['enero'], 1), 'texto' => Language::Numero($datos['enero'], 1) . ' °C', 'color' => 'coral'],
			['nombre' => 'Julio', 'valor' => round($datos['julio'], 1), 'texto' => Language::Numero($datos['julio'], 1) . ' °C', 'color' => 'a0'],
		]], ['tipo' => 'texto', 'texto' => 'Temperatura media del mes', 'y' => 1290, 'cuerpo' => 38, 'peso' => 400]]];
	}
}
