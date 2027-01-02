<?php

namespace helena\services\content\videographies;

/** Datos de cada lugar, sus pares y contenedores, censos disponibles y fuentes. */
abstract class Places
{
	protected Definitions $definiciones;
	private array $distribuciones = [];

	public function __construct(Definitions $definiciones)
	{
		$this->definiciones = $definiciones;
	}

	abstract public function Obtener(string $tipo, string $id): array;

	/** Contorno («anillos»), «centro» y «vecinos». */
	abstract public function Geometria(string $tipo, string $id): array;

	/** Solo el contorno: alcanza para dibujar las partes de un lugar. */
	abstract public function Contorno(string $tipo, string $id): array;

	/** Puntos de los establecimientos del lugar, por conjunto. */
	abstract public function Puntos(string $tipo, string $id): array;

	abstract public function Pais(): array;

	abstract public function Provincia(string $codigo): array;

	/** Los lugares del tipo que se comparan con el dado: los de su ciudad, su provincia o todo el país. */
	abstract public function Pares(string $tipo, array $lugar): array;

	/** Censos publicados, en orden: año => momento del operativo en años decimales. */
	abstract public function Censos(): array;

	abstract public function FuenteCensal(): string;

	abstract public function FuenteDeConjunto(string $conjunto): string;

	abstract public function AnioDeConjunto(string $conjunto): string;

	/** «medida»: una de las magnitudes físicas que no salen del censo, como la altitud o las lluvias. */
	abstract public function FuenteFisica(string $medida): string;

	public function AnioActual(): string
	{
		$anios = array_keys($this->Censos());
		return (string) end($anios);
	}

	/** Con un solo censo publicado no hay anterior: devuelve ese mismo. */
	public function AnioAnterior(): string
	{
		$anios = array_keys($this->Censos());
		$posicion = max(0, count($anios) - 2);
		return (string) $anios[$posicion];
	}

	/** Ciudad de un barrio, con el tipo de lugar que es: una ciudad autónoma figura como provincia y no como localidad. */
	public function CiudadDe(array $barrio): array
	{
		if ($this->definiciones->CiudadAutonoma($barrio['provincia']) !== null)
			return ['provincias', $this->Provincia($barrio['provincia'])];
		return ['localidades', $this->Obtener('localidades', $barrio['ciudad'])];
	}

	/** Clave del conjunto dentro del cual se comparan los lugares del mismo tipo. */
	protected function Grupo(string $tipo, array $lugar): string
	{
		$ambito = $this->definiciones->delimitaciones[$tipo]['ambito'];
		if ($ambito === 'provincia')
			return (string) $lugar['provincia'];
		if ($ambito === 'localidad')
			return (string) $lugar['ciudad'];
		return Definitions::WHOLE_COUNTRY;
	}

	/** Valores de una medida entre los pares, de menor a mayor. $medir devuelve null cuando el par no tiene dato suficiente. */
	public function Distribucion(string $tipo, array $lugar, string $clave, callable $medir): array
	{
		$cache = $tipo . '|' . $this->Grupo($tipo, $lugar) . '|' . $clave;
		if (!isset($this->distribuciones[$cache]))
		{
			$valores = [];
			foreach ($this->Pares($tipo, $lugar) as $par)
			{
				$valor = $medir($par);
				if ($valor !== null)
					$valores[] = $valor;
			}
			sort($valores);
			$this->distribuciones[$cache] = $valores;
		}
		return $this->distribuciones[$cache];
	}
}
