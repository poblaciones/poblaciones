<?php

namespace helena\services\content\videographies;

use helena\db\content\VideographyDefinitionsModel;
use InvalidArgumentException;
use minga\framework\Profiling;

/** Lo que una persona revisa (textos, plantillas, reglas), leído de las tablas
 *  con la misma forma que los JSON de «definitions». */
class Definitions
{
	private const PEERS_SCOPES = ['provincias' => 'provincia', 'localidades' => 'localidad'];
	public const WHOLE_COUNTRY = 'pais';

	public array $delimitaciones = [];
	public array $indicadores = [];
	public array $estrategias = [];
	public array $fichas = [];
	public array $recursos = [];
	public array $plantillas = [];
	public array $sintesis = [];
	public array $cierres = [];
	public string $version;

	/** Textos aprobados agrupados por dueño: «estrategia 3», «ficha 12», «plantilla 4» o «general». */
	private array $textos = [];

	public function __construct()
	{
		Profiling::BeginTimer();
		$model = new VideographyDefinitionsModel();
		$this->LeerTextos($model->ApprovedTexts());
		$this->LeerTemas($model->Topics());
		$this->LeerDelimitaciones($model->PlaceLevels(), $model->PlaceLevelTopics());
		$this->LeerIndicadores($model->Indicators());
		$this->LeerEstrategias($model->Strategies());
		$this->LeerFichas($model->Cards());
		$this->LeerPlantillas($model->Templates(), $model->TemplateSteps());
		$this->LeerRecursos($model->Resources(), $model->EnabledStyles());
		$this->cierres = $this->Textos('general', 'cierre');
		$this->version = substr(md5(json_encode([$this->delimitaciones, $this->indicadores, $this->estrategias, $this->fichas,
			$this->recursos, $this->plantillas, $this->sintesis, $this->cierres], JSON_THROW_ON_ERROR)), 0, 8);
		Profiling::EndTimer();
	}

	/** La definición de un tipo de delimitación, con las excepciones de la provincia aplicadas (partido, comuna). */
	public function Delimitacion(string $tipo, string $provincia): array
	{
		if (!isset($this->delimitaciones[$tipo]))
			throw new InvalidArgumentException('El tipo de delimitación «' . $tipo . '» no existe.');
		$definicion = $this->delimitaciones[$tipo];
		if (isset($definicion['excepciones'][$provincia]))
			$definicion = array_merge($definicion, $definicion['excepciones'][$provincia]);
		unset($definicion['excepciones']);
		return $definicion;
	}

	/** CABA es provincia y ciudad: su forma de nombrarse está entre las excepciones de las provincias. */
	public function CiudadAutonoma(string $provincia): ?array
	{
		if (isset($this->delimitaciones['provincias']['excepciones'][$provincia]))
			return $this->delimitaciones['provincias']['excepciones'][$provincia];
		return null;
	}

	private function LeerTextos(array $filas): void
	{
		foreach ($filas as $fila)
		{
			$dueno = 'general';
			if ($fila['vtx_videography_strategy_id'] !== null)
				$dueno = 'estrategia ' . $fila['vtx_videography_strategy_id'];
			elseif ($fila['vtx_videography_strategy_card_id'] !== null)
				$dueno = 'ficha ' . $fila['vtx_videography_strategy_card_id'];
			elseif ($fila['vtx_videography_topic_template_id'] !== null)
				$dueno = 'plantilla ' . $fila['vtx_videography_topic_template_id'];
			$caso = '';
			if ($fila['vtx_case'] !== null)
				$caso = $fila['vtx_case'];
			$this->textos[$dueno][$fila['vtx_purpose']][$caso][] = $fila['vtx_text'];
		}
	}

	private function Textos(string $dueno, string $uso, string $caso = ''): array
	{
		if (isset($this->textos[$dueno][$uso][$caso]))
			return $this->textos[$dueno][$uso][$caso];
		return [];
	}

	private function FrasesPorCaso(string $dueno): array
	{
		if (isset($this->textos[$dueno]['frase']))
			return $this->textos[$dueno]['frase'];
		return [];
	}

	private function LeerTemas(array $filas): void
	{
		foreach ($filas as $fila)
			$this->sintesis[$fila['vto_key']] = ['nombre' => $fila['vto_caption'], 'icono' => $fila['vto_icon'],
				'presentacion' => intval($fila['vto_is_presentation']) === 1, 'tema_del_sitio' => $fila['lgr_slug']];
	}

	private function LeerDelimitaciones(array $filas, array $temas): void
	{
		$temasPorNivel = [];
		foreach ($temas as $tema)
			$temasPorNivel[$tema['vpt_place_level_videography_id']][] = $tema['vto_key'];

		foreach ($filas as $fila)
		{
			$definicion = $this->DelimitacionDeFila($fila);
			if ($fila['exception_code'] === null)
			{
				$sintesis = [];
				if (isset($temasPorNivel[$fila['vpl_id']]))
					$sintesis = $temasPorNivel[$fila['vpl_id']];
				$definicion['sintesis'] = $sintesis;
				$this->delimitaciones[$fila['vpl_key']] = $definicion;
			}
			elseif (isset($this->delimitaciones[$fila['cpl_slug']]))
			{
				$this->delimitaciones[$fila['cpl_slug']]['excepciones'][$fila['exception_code']] = [
					'rotulo' => $definicion['rotulo'], 'genero' => $definicion['genero'], 'voz' => $definicion['voz'],
					'partes' => $definicion['partes']];
			}
		}
	}

	private function DelimitacionDeFila(array $fila): array
	{
		$ambito = self::WHOLE_COUNTRY;
		if (isset(self::PEERS_SCOPES[$fila['peers_slug']]))
			$ambito = self::PEERS_SCOPES[$fila['peers_slug']];

		$partes = null;
		if ($fila['parts_slug'] !== null)
		{
			$voz = json_decode($fila['vpl_parts_voice'], true, 512, JSON_THROW_ON_ERROR);
			$partes = ['tipo' => $fila['parts_slug'], 'plural' => $voz['plural'], 'genero' => $voz['genero']];
		}

		$definicion = [
			'nombre' => $fila['cpl_caption_plural'], 'rotulo' => $fila['vpl_label'], 'ambito' => $ambito, 'nivel' => intval($fila['level_id']),
			'genero' => $fila['vpl_gender'],
			'voz' => ['lugar' => $fila['vpl_voice_place'], 'del_lugar' => $fila['vpl_voice_of_place'],
				'en_lugar' => $fila['vpl_voice_in_place'], 'pares' => $fila['vpl_voice_peers']],
			'referencias' => json_decode($fila['vpl_references'], true, 512, JSON_THROW_ON_ERROR),
			'partes' => $partes,
		];
		if (intval($fila['vpl_uses_article']) === 1)
			$definicion['con_articulo'] = true;
		if ($fila['vpl_title_format'] !== null)
			$definicion['nombre_en_titulo'] = $fila['vpl_title_format'];
		return $definicion;
	}

	private function LeerIndicadores(array $filas): void
	{
		foreach ($filas as $fila)
		{
			$indicador = ['nombre' => $fila['vin_caption'], 'unidad' => $fila['vin_unit'], 'base' => $fila['vin_unit'],
				'icono' => $fila['vin_icon'], 'categoria' => $fila['vin_measure_category_id']];
			if ($fila['vto_key'] !== null)
				$indicador['tema'] = $fila['vto_key'];
			if ($fila['vin_short_caption'] !== null)
				$indicador['corto'] = $fila['vin_short_caption'];
			if ($fila['vin_figure'] !== null)
				$indicador['silueta'] = $fila['vin_figure'];
			if ($fila['vin_minimum_change'] !== null)
				$indicador['cambio_minimo'] = floatval($fila['vin_minimum_change']);
			if ($fila['vin_highlight'] !== null)
				$indicador['destacar'] = $fila['vin_highlight'];
			if (intval($fila['vin_is_sensitive']) === 1)
				$indicador['sensible'] = true;
			if ($fila['vin_voice_unit'] !== null)
			{
				$indicador['voz'] = ['unidad' => $fila['vin_voice_unit'], 'singular' => $fila['vin_voice_singular'],
					'plural' => $fila['vin_voice_plural'], 'sujeto' => $fila['vin_voice_subject']];
			}
			if ($fila['vin_options'] !== null)
				$indicador = array_merge($indicador, json_decode($fila['vin_options'], true, 512, JSON_THROW_ON_ERROR));
			if (isset($indicador['auxiliar']))
				unset($indicador['unidad']);
			$this->indicadores[$fila['vin_key']] = $indicador;
		}
	}

	private function LeerEstrategias(array $filas): void
	{
		foreach ($filas as $fila)
			$this->estrategias[$fila['vst_key']] = ['que_hace' => $fila['vst_description'], 'necesidad' => $fila['vst_need'],
				'casos' => $this->FrasesPorCaso('estrategia ' . $fila['vst_id'])];
	}

	private function LeerFichas(array $filas): void
	{
		foreach ($filas as $fila)
		{
			$ficha = ['estrategia' => $fila['vst_key'], 'titulo' => $this->Textos('ficha ' . $fila['vca_id'], 'titulo')];
			if ($fila['vin_key'] !== null)
				$ficha['indicador'] = $fila['vin_key'];
			if ($fila['vca_options'] !== null)
				$ficha = array_merge($ficha, json_decode($fila['vca_options'], true, 512, JSON_THROW_ON_ERROR));
			$frases = $this->FrasesPorCaso('ficha ' . $fila['vca_id']);
			if (count($frases) > 0)
				$ficha['voz'] = $frases;
			$this->fichas[$fila['vca_key']] = $ficha;
		}
	}

	private function LeerPlantillas(array $filas, array $pasos): void
	{
		$secuencias = [];
		foreach ($pasos as $paso)
			$secuencias[$paso['vts_videography_topic_template_id']][] = json_decode($paso['vts_cards'], true, 512, JSON_THROW_ON_ERROR);

		foreach ($filas as $fila)
		{
			$dueno = 'plantilla ' . $fila['vte_id'];
			$requiere = [];
			if ($fila['vte_requires'] !== null)
				$requiere = json_decode($fila['vte_requires'], true, 512, JSON_THROW_ON_ERROR);
			$plantilla = [
				'tema' => $fila['vto_key'], 'nombre' => $fila['vte_caption'], 'requiere' => $requiere,
				'apertura' => $this->Textos($dueno, 'apertura'),
				'iconos' => json_decode($fila['vte_icons'], true, 512, JSON_THROW_ON_ERROR),
				'titulos' => $this->Titulos($dueno, ''),
				'secuencia' => $secuencias[$fila['vte_id']],
			];
			$deNombreLargo = $this->Titulos($dueno, 'nombre_largo');
			if (count($deNombreLargo) > 0)
				$plantilla['titulo_de_nombre_largo'] = $deNombreLargo[0];
			$this->plantillas[$fila['vte_key']] = $plantilla;
		}
	}

	/** Volanta y título de una misma opción comparten el orden. */
	private function Titulos(string $dueno, string $caso): array
	{
		$volantas = $this->Textos($dueno, 'volanta', $caso);
		$titulos = [];
		foreach ($this->Textos($dueno, 'titulo', $caso) as $posicion => $titulo)
			$titulos[] = ['volanta' => $volantas[$posicion], 'titulo' => $titulo];
		return $titulos;
	}

	private function LeerRecursos(array $recursos, array $estilos): void
	{
		foreach ($recursos as $fila)
		{
			$recurso = ['recurso' => $fila['vre_key'], 'bloque' => $fila['vre_block'], 'peso' => intval($fila['vre_weight']),
				'descripcion' => $fila['vre_description']];
			if ($fila['vre_requires'] !== null)
				$recurso['requiere'] = json_decode($fila['vre_requires'], true, 512, JSON_THROW_ON_ERROR);
			$this->recursos[$fila['vre_need']][] = $recurso;
		}
		$this->recursos['estilos'] = [];
		foreach ($estilos as $fila)
			$this->recursos['estilos'][$fila['vsl_kind']][] = $fila['vsl_key'];
	}
}
