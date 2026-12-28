<?php

namespace helena\services\content\videographies;

use InvalidArgumentException;
use RuntimeException;
use minga\framework\Profiling;

/** Elige la plantilla de un lugar para un tema y arma el guion completo que reproduce el cliente. */
class Composer
{
	private const MEDIDAS_FISICAS = ['altitud', 'desnivel', 'estaciones', 'lluvia_anual', 'temperatura'];
	private const LARGO_DE_NOMBRE_EN_EL_TITULO = 32;
	private const PALABRAS_POR_SEGUNDO = 2.4;
	private const SEGUNDOS_POR_ESCENA = 4.6;
	private const SEGUNDOS_MINIMOS = 44;
	private const SEGUNDOS_MAXIMOS = 62;
	private const ESCENAS_MINIMAS = 5;
	private const PUNTAJE_DESTACADO = 1.5;
	private const VERSION_DEL_FORMATO = 5;

	private Definitions $definiciones;
	private Places $lugares;

	public function __construct(Definitions $definiciones, Places $lugares)
	{
		$this->definiciones = $definiciones;
		$this->lugares = $lugares;
	}

	/** Temas que se pueden ofrecer para un lugar, con la cantidad de plantillas aplicables. */
	public function Temas(string $tipo, string $id): array
	{
		Profiling::BeginTimer();
		$temas = [];
		foreach ($this->definiciones->delimitaciones[$tipo]['sintesis'] as $tema)
		{
			$aplicables = $this->PlantillasAplicables($tipo, $id, $tema);
			if (count($aplicables) > 0)
				$temas[$tema] = array_keys($aplicables);
		}
		Profiling::EndTimer();
		return $temas;
	}

	/** Plantillas del tema que se pueden aplicar al lugar, cada una con sus escenas ya calculadas. */
	public function PlantillasAplicables(string $tipo, string $id, string $tema): array
	{
		$lugar = $this->lugares->Obtener($tipo, $id);
		$estrategias = new Strategies($this->definiciones, $this->lugares, $tipo, $lugar);
		$calculadas = [];
		$aplicables = [];
		foreach ($this->definiciones->plantillas as $clave => $plantilla)
		{
			if ($plantilla['tema'] === $tema)
			{
				$escenas = $this->Seleccionar($plantilla, $estrategias, $lugar, $calculadas);
				if ($escenas !== null)
					$aplicables[$clave] = $escenas;
			}
		}
		return $aplicables;
	}

	// ---- Selección de fichas -----------------------------------------------------------------------------------

	private function Calcular(string $referencia, Strategies $estrategias, array &$calculadas): ?array
	{
		if (!array_key_exists($referencia, $calculadas))
		{
			$ficha = $this->definiciones->fichas[$referencia];
			$hechos = $estrategias->Calcular($ficha);
			if ($hechos !== null && isset($ficha['omitir']) && in_array($hechos['caso'], $ficha['omitir'], true))
				$hechos = null;
			$calculadas[$referencia] = null;
			if ($hechos !== null)
				$calculadas[$referencia] = ['referencia' => $referencia, 'ficha' => $ficha, 'hechos' => $hechos];
		}
		return $calculadas[$referencia];
	}

	private function Seleccionar(array $plantilla, Strategies $estrategias, array $lugar, array &$calculadas): ?array
	{
		if (!$this->CumpleRequisitos($plantilla, $estrategias, $lugar, $calculadas))
			return null;
		$elegidas = [];
		$opcionales = [];
		foreach ($plantilla['secuencia'] as $posicion => $paso)
		{
			if (is_string($paso))
				$escena = $this->Calcular($paso, $estrategias, $calculadas);
			elseif (isset($paso['una_de']))
				$escena = $this->LaMasMarcada($paso['una_de'], $estrategias, $calculadas, $elegidas);
			else
			{
				$escena = null;
				$opcional = $this->Calcular($paso['opcional'], $estrategias, $calculadas);
				if ($opcional !== null)
					$opcionales[$posicion] = $opcional;
			}
			if ($escena !== null && !$this->Repite($escena, $elegidas))
				$elegidas[$posicion] = $escena;
		}
		$elegidas = $this->AjustarDuracion($elegidas, $opcionales, $plantilla);
		$minimo = self::ESCENAS_MINIMAS;
		if (isset($plantilla['requiere']['minimo_de_escenas']))
			$minimo = $plantilla['requiere']['minimo_de_escenas'];
		if (count($elegidas) < $minimo)
			return null;
		return array_values($elegidas);
	}

	private function CumpleRequisitos(array $plantilla, Strategies $estrategias, array $lugar, array &$calculadas): bool
	{
		$requiere = $plantilla['requiere'];
		if (isset($requiere['partes']) && count($lugar['partes']) < $requiere['partes'])
			return false;
		if (isset($requiere['fichas']))
		{
			foreach ($requiere['fichas'] as $referencia)
			{
				if ($this->Calcular($referencia, $estrategias, $calculadas) === null)
					return false;
			}
		}
		if (isset($requiere['casos']))
		{
			foreach ($requiere['casos'] as $referencia => $casos)
			{
				if (!in_array($this->Calcular($referencia, $estrategias, $calculadas)['hechos']['caso'], $casos, true))
					return false;
			}
		}
		if (isset($requiere['evolucion_en']))
		{
			$presentes = array_filter($requiere['evolucion_en'], fn($referencia) => $this->Calcular($referencia, $estrategias, $calculadas) !== null);
			return count($presentes) > 0;
		}
		return true;
	}

	/** Entre las alternativas, la de mayor puntaje que no repita indicador ni estrategia de una escena ya elegida. */
	private function LaMasMarcada(array $referencias, Strategies $estrategias, array &$calculadas, array $elegidas): ?array
	{
		$mejor = null;
		foreach ($referencias as $referencia)
		{
			$escena = $this->Calcular($referencia, $estrategias, $calculadas);
			if ($escena !== null && !$this->Repite($escena, $elegidas))
			{
				if ($mejor === null || $escena['hechos']['puntaje'] > $mejor['hechos']['puntaje'])
					$mejor = $escena;
			}
		}
		return $mejor;
	}

	private function Repite(array $escena, array $elegidas): bool
	{
		foreach ($elegidas as $elegida)
		{
			if ($elegida['referencia'] === $escena['referencia'])
				return true;
			$mismaEstrategia = $elegida['ficha']['estrategia'] === $escena['ficha']['estrategia'];
			$tieneIndicador = isset($elegida['ficha']['indicador'], $escena['ficha']['indicador']);
			if ($mismaEstrategia && $tieneIndicador && $elegida['ficha']['indicador'] === $escena['ficha']['indicador'])
				return true;
		}
		return false;
	}

	private function AjustarDuracion(array $elegidas, array $opcionales, array $plantilla): array
	{
		while (count($opcionales) > 0 && $this->DuracionEstimada($elegidas) < self::SEGUNDOS_MINIMOS)
		{
			uasort($opcionales, fn($una, $otra) => $otra['hechos']['puntaje'] <=> $una['hechos']['puntaje']);
			$posicion = array_key_first($opcionales);
			if (!$this->Repite($opcionales[$posicion], $elegidas))
				$elegidas[$posicion] = $opcionales[$posicion];
			unset($opcionales[$posicion]);
		}
		ksort($elegidas);
		$obligatorias = [];
		if (isset($plantilla['requiere']['fichas']))
			$obligatorias = $plantilla['requiere']['fichas'];
		while ($this->DuracionEstimada($elegidas) > self::SEGUNDOS_MAXIMOS)
		{
			$prescindibles = array_filter($elegidas, fn($escena) => !in_array($escena['referencia'], $obligatorias, true));
			uasort($prescindibles, fn($una, $otra) => $una['hechos']['puntaje'] <=> $otra['hechos']['puntaje']);
			unset($elegidas[array_key_first($prescindibles)]);
		}
		return $elegidas;
	}

	private function DuracionEstimada(array $escenas): float
	{
		$segundosDePortadaYCierre = 11;
		$total = $segundosDePortadaYCierre;
		foreach ($escenas as $escena)
		{
			$frases = $this->Frases($escena);
			$total += self::DuracionDeTexto(Language::Completar($frases[0], $escena['hechos']['variables'] + $this->SinLugar()));
		}
		return $total;
	}

	/** Expresiones de largo típico, para estimar la duración antes de conocer el lugar. */
	private function SinLugar(): array
	{
		return ['lugar' => 'el municipio', 'del_lugar' => 'del municipio', 'en_lugar' => 'en el municipio'];
	}

	private static function DuracionDeTexto(string $texto): float
	{
		return max(count(explode(' ', $texto)) / self::PALABRAS_POR_SEGUNDO, self::SEGUNDOS_POR_ESCENA);
	}

	private function Frases(array $escena): array
	{
		$caso = $escena['hechos']['caso'];
		if (isset($escena['ficha']['voz'][$caso]))
			return $escena['ficha']['voz'][$caso];
		$porOmision = $this->definiciones->estrategias[$escena['ficha']['estrategia']]['casos'];
		if (!isset($porOmision[$caso]))
			throw new RuntimeException('La ficha «' . $escena['referencia'] . '» no tiene frase para el caso «' . $caso . '».');
		return $porOmision[$caso];
	}

	/** Las redacciones que menos se usaron hasta ahora en el guion, para que dos escenas no digan lo suyo con el mismo molde. */
	private static function SinRepetir(array $frases, array $usadas): array
	{
		$usos = array_map(fn($frase) => count(array_keys($usadas, $frase, true)), $frases);
		$minimo = min($usos);
		return array_values(array_filter($frases, fn($frase, $posicion) => $usos[$posicion] === $minimo, ARRAY_FILTER_USE_BOTH));
	}

	// ---- Armado del guion --------------------------------------------------------------------------------------

	/** «anteriores»: elecciones ya mostradas, para conservarlas. «vuelta»: cambia el sorteo al rehacer. */
	public function Componer(string $tipo, string $id, string $tema, ?string $plantillaPedida = null, array $anteriores = [], int $vuelta = 0): ?array
	{
		Profiling::BeginTimer();
		$aplicables = $this->PlantillasAplicables($tipo, $id, $tema);
		if (count($aplicables) === 0)
		{
			Profiling::EndTimer();
			return null;
		}
		$semilla = $tipo . '|' . $id . '|' . $tema;
		if ($vuelta > 0)
			$semilla .= '|vuelta ' . $vuelta;
		$elecciones = new Choices(new Randomness($semilla), $anteriores);
		$clave = $this->SortearPlantilla($aplicables, $elecciones);
		if ($plantillaPedida !== null)
		{
			if (!isset($aplicables[$plantillaPedida]))
				throw new InvalidArgumentException('La plantilla «' . $plantillaPedida . '» no se puede aplicar a este lugar.');
			$clave = $plantillaPedida;
			$elecciones = new Choices(new Randomness($semilla . '|' . $clave), []);
		}
		$lugar = $this->lugares->Obtener($tipo, $id);
		$escenas = $this->ConservarEscenas($tipo, $lugar, $elecciones->EscenasAnteriores($clave), $aplicables[$clave]);
		$guion = $this->Armar($tipo, $lugar, $clave, $escenas, $elecciones);
		$guion['elecciones'] = $elecciones->Hechas();
		$guion['vuelta'] = $vuelta;
		Profiling::EndTimer();
		return $guion;
	}

	/** Las mismas escenas de la versión anterior, si todas siguen teniendo datos; si falta alguna, las que correspondan ahora. */
	private function ConservarEscenas(string $tipo, array $lugar, array $referencias, array $actuales): array
	{
		if (count($referencias) === 0 || $referencias === array_column($actuales, 'referencia'))
			return $actuales;
		$estrategias = new Strategies($this->definiciones, $this->lugares, $tipo, $lugar);
		$calculadas = [];
		$escenas = [];
		foreach ($referencias as $referencia)
		{
			if (!isset($this->definiciones->fichas[$referencia]))
				return $actuales;
			$escena = $this->Calcular($referencia, $estrategias, $calculadas);
			if ($escena === null)
				return $actuales;
			$escenas[] = $escena;
		}
		return $escenas;
	}

	/** Las plantillas con más resultados destacados tienen más probabilidad. */
	private function SortearPlantilla(array $aplicables, Choices $elecciones): string
	{
		$opciones = [];
		foreach ($aplicables as $clave => $escenas)
		{
			$destacadas = array_filter($escenas, fn($escena) => $escena['hechos']['puntaje'] >= self::PUNTAJE_DESTACADO);
			$opciones[] = ['clave' => $clave, 'peso' => 1 + count($destacadas)];
		}
		return $elecciones->ElegirPorPeso('plantilla', $opciones, 'clave')['clave'];
	}

	private function Armar(string $tipo, array $lugar, string $clave, array $escenas, Choices $elecciones): array
	{
		$plantilla = $this->definiciones->plantillas[$clave];
		$delimitacion = $this->definiciones->Delimitacion($tipo, $lugar['provincia']);
		$geometria = $this->lugares->Geometria($tipo, (string) $lugar['id']);
		$visuales = new Visuals($this->definiciones, $this->lugares, $elecciones, $tipo, $lugar);
		$variables = $this->VariablesDelLugar($delimitacion, $escenas);
		$estilos = $this->definiciones->recursos['estilos'];
		$elecciones->AnotarEscenas(array_column($escenas, 'referencia'));
		$portada = $elecciones->Elegir('portada', $estilos['portada']);
		$titulo = $elecciones->Elegir('titulo', $this->TitulosPosibles($plantilla, $this->NombreParaElTitulo($tipo, $lugar)));
		$variables['ubicacion'] = $this->Ubicacion($lugar, $delimitacion);

		$guion = [
			'id' => $tipo . '-' . $lugar['id'] . '-' . $clave,
			'formato' => self::VERSION_DEL_FORMATO,
			'definiciones' => $this->definiciones->version,
			'tema' => $plantilla['tema'],
			'plantilla' => $clave,
			'lugar' => ['tipo' => $tipo, 'id' => $lugar['id'], 'nombre' => $lugar['nombre'], 'contexto' => $this->Contexto($tipo, $lugar, $delimitacion)],
			'volanta' => $this->CompletarTitulo($tipo, $titulo['volanta'], $lugar, $variables),
			'titulo' => Language::Renglones($this->CompletarTitulo($tipo, $titulo['titulo'], $lugar, $variables)),
			'estilo' => $this->Estilo($estilos, $elecciones),
			'portada' => ['variante' => $portada, 'iconos' => $plantilla['iconos']],
			'mapa' => ['provincias' => $lugar['provincias'], 'anillos' => $geometria['anillos'], 'centro' => $geometria['centro'], 'vecinos' => $geometria['vecinos'], 'marco' => $this->Marco($tipo, $lugar)],
			'lineas' => [$this->Linea('portada', $elecciones->Elegir('apertura', $plantilla['apertura']), $variables)],
			'escenas' => [],
			'fuentes' => [],
		];
		if ($portada === 'mapa')
			$guion['escenas']['portada'] = ['bloques' => [], 'mapa' => $visuales->VistaDeContexto('')];

		$modelos = [];
		foreach ($escenas as $escena)
		{
			$nombre = $escena['referencia'];
			$resuelta = $visuales->Resolver($nombre, $escena['ficha'], $escena['hechos']);
			$propias = $escena['hechos']['variables'] + $variables;
			$frase = $elecciones->Elegir('frase de ' . $nombre, self::SinRepetir($this->Frases($escena), $modelos), $this->Frases($escena));
			$modelos[] = $frase;
			$guion['lineas'][] = $this->Linea($nombre, $frase, $propias);
			$guion['escenas'][$nombre] = $this->Escena($escena, $resuelta, $propias, $elecciones);
			$guion['fuentes'][] = $this->FuenteDe($escena);
		}
		$guion['lineas'][] = $this->Linea('cierre', $elecciones->Elegir('cierre', $this->definiciones->cierres), $variables);
		$guion['graficos'] = $visuales->graficos;
		$guion['fuente'] = $this->Fuente(array_unique($guion['fuentes']));
		unset($guion['fuentes']);
		return $guion;
	}

	private function VariablesDelLugar(array $delimitacion, array $escenas): array
	{
		$voz = $delimitacion['voz'];
		$anios = [];
		foreach ($escenas as $escena)
		{
			if (isset($escena['hechos']['variables']['desde']) && $escena['ficha']['estrategia'] !== 'etapas')
				$anios[] = $escena['hechos']['variables']['desde'];
		}
		$desde = $this->lugares->AnioAnterior();
		if (count($anios) > 0)
			$desde = min($anios);
		$alLugar = 'a ' . $voz['lugar'];
		if (str_starts_with($voz['lugar'], 'el '))
			$alLugar = 'al ' . mb_substr($voz['lugar'], 3);
		return ['lugar' => $voz['lugar'], 'del_lugar' => $voz['del_lugar'], 'en_lugar' => $voz['en_lugar'], 'al_lugar' => $alLugar, 'pares' => $voz['pares'],
			'desde' => $desde, 'hasta' => $this->lugares->AnioActual(),
			'periodo' => Language::Periodo($desde, $this->lugares->AnioActual()), 'decadas' => Language::Decadas($desde, $this->lugares->AnioActual())];
	}

	private function Estilo(array $estilos, Choices $elecciones): array
	{
		$estilo = [];
		foreach (['color', 'titulos', 'paleta', 'musica'] as $aspecto)
			$estilo[$aspecto] = $elecciones->Elegir($aspecto, $estilos[$aspecto]);
		return $estilo;
	}

	private function Linea(string $escena, string $frase, array $variables): array
	{
		return ['escena' => $escena, 'texto' => Language::Completar($frase, $variables), 'tramos' => Language::Tramos($frase, $variables), 'frase' => $frase, 'fonetica' => '', 'minimo' => self::SEGUNDOS_POR_ESCENA];
	}

	private function Escena(array $escena, array $resuelta, array $variables, Choices $elecciones): array
	{
		if (isset($escena['hechos']['datos']['indicador']))
		{
			$indicador = $this->definiciones->indicadores[$escena['hechos']['datos']['indicador']];
			$variables['nombre_del_indicador'] = $indicador['nombre'];
			foreach (['corto', 'titulo'] as $abreviado)
			{
				if (isset($indicador[$abreviado]))
					$variables['nombre_del_indicador'] = $indicador[$abreviado];
			}
		}
		if (isset($variables['desde'], $variables['hasta']) && $variables['desde'] !== '' && $escena['ficha']['estrategia'] !== 'etapas')
			$variables['periodo'] = Language::Periodo($variables['desde'], $this->lugares->AnioActual());
		$resultado = [
			'titulo' => Language::Completar($elecciones->Elegir('rótulo de ' . $escena['referencia'], $escena['ficha']['titulo']), $variables),
			'ficha' => $escena['referencia'],
			'caso' => $escena['hechos']['caso'],
			'recurso' => $resuelta['recurso'],
			'puntaje' => round($escena['hechos']['puntaje'], 2),
			'bloques' => $resuelta['bloques'],
		];
		if ($resuelta['mapa'] !== null)
			$resultado['mapa'] = $resuelta['mapa'];
		return $resultado;
	}

	/** Dónde está el lugar dentro del recorrido de la página: «San Luis > Municipios», o «Provincias». */
	private function Ubicacion(array $lugar, array $delimitacion): string
	{
		if ($lugar['id'] === $this->lugares->Pais()['id'])
			return 'Todo el país';
		$pares = Language::ConMayuscula($delimitacion['voz']['pares']);
		if ($delimitacion['ambito'] === 'localidad')
			return $this->lugares->CiudadDe($lugar)[1]['nombre'] . ' > ' . $pares;
		if ($delimitacion['ambito'] === 'provincia')
			return $this->lugares->Provincia($lugar['provincia'])['nombre'] . ' > ' . $pares;
		return $pares;
	}

	/** «Patagónico» o «Tucumán» no dicen por sí solos que son un clima o una región judicial. */
	private function NombreParaElTitulo(string $tipo, array $lugar): string
	{
		$delimitacion = $this->definiciones->delimitaciones[$tipo];
		if (isset($delimitacion['nombre_en_titulo']))
			return str_replace('{nombre}', preg_replace('/^De /u', 'de ', $lugar['nombre']), $delimitacion['nombre_en_titulo']);
		if ($lugar['nombre'] === 'Pampeana')
			return 'región Pampeana';
		return $lugar['nombre'];
	}

	private function CompletarTitulo(string $tipo, string $plantilla, array $lugar, array $variables): string
	{
		$nombre = $this->NombreParaElTitulo($tipo, $lugar);
		$delimitacion = $this->definiciones->delimitaciones[$tipo];
		$conArticulo = $nombre;
		if (isset($delimitacion['con_articulo']))
			$conArticulo = Language::ArticuloDe($nombre) . $nombre;
		// El artículo solo hace falta dentro de la oración: «Las lluvias en la Cuenca del río Dulce».
		if (str_starts_with($nombre, 'clima '))
			$plantilla = str_replace('El clima de {nombre}', 'El {nombre}', $plantilla);
		$plantilla = preg_replace('/\b(de|en|por|Habitar) \{nombre\}/u', '$1 {nombre_con_articulo}', $plantilla);
		return Language::Completar($plantilla, ['nombre' => $nombre, 'nombre_con_articulo' => $conArticulo] + $variables);
	}

	/** Un nombre muy largo va en la volanta, que admite más texto que el título. */
	private function TitulosPosibles(array $plantilla, string $nombre): array
	{
		if (mb_strlen($nombre) <= self::LARGO_DE_NOMBRE_EN_EL_TITULO)
			return $plantilla['titulos'];
		if (isset($plantilla['titulo_de_nombre_largo']))
			return [$plantilla['titulo_de_nombre_largo']];
		return array_values(array_filter($plantilla['titulos'], fn($titulo) => $titulo['volanta'] === '{nombre}'));
	}

	private function Contexto(string $tipo, array $lugar, array $delimitacion): string
	{
		$ambito = $this->definiciones->delimitaciones[$tipo]['ambito'];
		if ($ambito === 'pais')
			return $delimitacion['rotulo'];
		if ($ambito === 'localidad' && $this->definiciones->CiudadAutonoma($lugar['provincia']) === null)
			return $delimitacion['rotulo'] . ' de ' . $this->lugares->Obtener('localidades', $lugar['ciudad'])['nombre'];
		return $delimitacion['rotulo'] . ', ' . $this->lugares->Provincia($lugar['provincia'])['nombre'];
	}

	/** Contorno del ámbito que rodea al lugar cuando no es una provincia: la ciudad de un barrio. */
	private function Marco(string $tipo, array $lugar): ?array
	{
		if ($this->definiciones->delimitaciones[$tipo]['ambito'] !== 'localidad')
			return null;
		[$tipoDeCiudad, $ciudad] = $this->lugares->CiudadDe($lugar);
		return $this->lugares->Geometria($tipoDeCiudad, (string) $ciudad['id'])['anillos'];
	}

	private function FuenteDe(array $escena): string
	{
		$estrategia = $escena['ficha']['estrategia'];
		if ($estrategia === 'establecimientos')
			return $this->lugares->FuenteDeConjunto($escena['ficha']['conjunto'][0]);
		if ($escena['referencia'] === 'escuelas_gestion')
			return $this->lugares->FuenteDeConjunto('primarias');
		if ($estrategia === 'medida' && in_array($escena['ficha']['medida'], self::MEDIDAS_FISICAS, true))
			return $this->lugares->FuenteFisica($escena['ficha']['medida']);
		return $this->lugares->FuenteCensal();
	}

	private function Fuente(array $fuentes): string
	{
		return 'Fuente: ' . implode('; ', $fuentes) . '.';
	}
}
