<?php

namespace helena\services\content\videographies;

use helena\db\content\PlaceCalculationModel;
use helena\db\content\VideographyPlaceModel;
use InvalidArgumentException;
use minga\framework\Profiling;

/** Los lugares del sitio, con los datos calculados en content_place y en el catálogo publicado. */
class PublishedPlaces extends Places
{
	public const MINIMUM_POPULATION = 500;
	public const MINIMUM_HOUSEHOLDS = 120;

	private const OUTLINE_DETAIL = 420;
	private const NEIGHBOR_DETAIL = 90;
	private const NEIGHBORS = 9;
	private const MAXIMUM_POINTS = 1200;
	private const AREA_UNIT = 1000000;
	private const PROVINCES = 'provincias';
	private const LOCALITIES = 'localidades';
	private const SHORT_NAMES = [
		'Ciudad Autónoma de Buenos Aires' => 'Ciudad de Buenos Aires',
		'Tierra del Fuego, Antártida e Islas del Atlántico Sur' => 'Tierra del Fuego',
	];

	private VideographyPlaceModel $model;
	private array $places = [];
	private array $placeIdByItem = [];
	private array $children = [];
	private array $members = [];
	private array $containers = [];
	private array $categories = [];
	private array $setCategories = [];
	private array $built = [];
	private array $geometries = [];
	private array $outlines = [];
	private array $points = [];
	private array $setEditions = [];
	private array $pointSources = [];
	private ?array $censuses = null;
	private ?array $country = null;

	public function __construct(Definitions $definiciones)
	{
		Profiling::BeginTimer();
		parent::__construct($definiciones);
		$this->model = new VideographyPlaceModel();
		$this->LoadTree();
		$this->LoadCategories();
		Profiling::EndTimer();
	}

	private function LoadTree() : void
	{
		foreach ($this->model->AllPlaces() as $row)
		{
			$placeId = intval($row['Id']);
			$this->places[$placeId] = $row;
			$this->placeIdByItem[intval($row['ItemId'])] = $placeId;
			if ($row['ParentId'] !== null)
				$this->children[intval($row['ParentId'])][] = $placeId;
		}
		foreach ($this->model->Members() as $row)
		{
			$this->members[intval($row['PlaceId'])][] = intval($row['MemberId']);
			$this->containers[intval($row['MemberId'])][] = intval($row['PlaceId']);
		}
	}

	private function LoadCategories() : void
	{
		foreach ($this->model->Categories() as $row)
		{
			$id = intval($row['Id']);
			if ($row['MeasureKey'] === 'poblacion')
				$this->categories['poblacion'] = $id;
			elseif ($row['MeasureKey'] === 'hogares')
				$this->categories['hogares'] = $id;
			elseif ($row['Kind'] === 'C')
				$this->setCategories[$row['MeasureKey']] = $id;
		}
	}

	public function PlaceId(int $itemId) : ?int
	{
		if (isset($this->placeIdByItem[$itemId]))
			return $this->placeIdByItem[$itemId];
		return null;
	}

	/** Tipo de delimitación del lugar: la clave de su nivel. */
	public function TypeOf(int $itemId) : ?string
	{
		$placeId = $this->PlaceId($itemId);
		if ($placeId === null)
			return null;
		$levelId = intval($this->places[$placeId]['LevelId']);
		foreach ($this->definiciones->delimitaciones as $tipo => $definicion)
		{
			if ($definicion['nivel'] === $levelId)
				return $tipo;
		}
		return null;
	}

	/** Los lugares muy chicos no tienen videografías: sus porcentajes no son representativos. */
	public function HasEnoughData(string $tipo, array $lugar) : bool
	{
		$anio = $this->AnioActual();
		if (!isset($lugar['poblacion'][$anio], $lugar['hogares'][$anio]))
			return false;
		$lacksCity = $this->definiciones->delimitaciones[$tipo]['ambito'] === 'localidad' && $lugar['ciudad'] === null
			&& $this->definiciones->CiudadAutonoma($lugar['provincia']) === null;
		return !$lacksCity && $lugar['poblacion'][$anio] >= self::MINIMUM_POPULATION
			&& $lugar['hogares'][$anio] >= self::MINIMUM_HOUSEHOLDS;
	}

	public function Obtener(string $tipo, string $id): array
	{
		$placeId = $this->PlaceId(intval($id));
		if ($placeId === null || $this->TypeOf(intval($id)) === null)
			throw new InvalidArgumentException('No existe el lugar ' . $id . ' entre los de tipo «' . $tipo . '».');
		$this->Load([$placeId]);
		return $this->built[$placeId];
	}

	public function Provincia(string $codigo): array
	{
		foreach ($this->places as $placeId => $place)
		{
			if ($place['LevelSlug'] === self::PROVINCES && $place['Code'] === $codigo)
			{
				$this->Load([$placeId]);
				return $this->built[$placeId];
			}
		}
		throw new InvalidArgumentException('No existe la provincia de código ' . $codigo . '.');
	}

	public function Pais(): array
	{
		if ($this->country === null)
		{
			foreach ($this->places as $placeId => $place)
			{
				if (intval($place['IsCountry']) === 1)
				{
					$this->Load([$placeId]);
					$this->country = $this->built[$placeId];
				}
			}
			if ($this->country === null)
				throw new InvalidArgumentException('Falta el lugar del país.');
		}
		return $this->country;
	}

	public function Pares(string $tipo, array $lugar): array
	{
		Profiling::BeginTimer();
		$levelId = $this->definiciones->delimitaciones[$tipo]['nivel'];
		$group = $this->Grupo($tipo, $lugar);
		$candidates = [];
		foreach ($this->places as $placeId => $place)
		{
			if (intval($place['LevelId']) === $levelId && $this->BelongsToGroup($tipo, $placeId, $group))
				$candidates[] = $placeId;
		}
		$this->Load($candidates);
		$peers = [];
		foreach ($candidates as $placeId)
		{
			if ($this->HasEnoughData($tipo, $this->built[$placeId]))
				$peers[$this->built[$placeId]['id']] = $this->built[$placeId];
		}
		Profiling::EndTimer();
		return $peers;
	}

	private function BelongsToGroup(string $tipo, int $placeId, string $group) : bool
	{
		$ambito = $this->definiciones->delimitaciones[$tipo]['ambito'];
		if ($ambito === 'provincia')
			return $this->ProvinceCodes($placeId)[0] === $group;
		if ($ambito === 'localidad')
			return (string) $this->CityOf($placeId) === $group;
		return true;
	}

	/** Códigos de las provincias donde está el lugar; las agrupaciones pueden abarcar varias, primero las más pobladas. */
	private function ProvinceCodes(int $placeId) : array
	{
		$ancestor = $this->Ancestor($placeId, self::PROVINCES);
		if ($ancestor !== null)
			return [(string) $this->places[$ancestor]['Code']];

		$population = [];
		foreach ($this->Descendants($placeId) as $descendantId)
		{
			$province = $this->Ancestor($descendantId, self::PROVINCES);
			if ($province !== null)
				$population[(string) $this->places[$province]['Code']] = intval($this->places[$province]['Population']);
		}
		if (count($population) === 0)
			return [''];
		arsort($population);
		return array_map('strval', array_keys($population));
	}

	/** Lo que el lugar contiene, por la cadena de contenedores o como miembro. */
	private function Descendants(int $placeId) : array
	{
		$pending = [$placeId];
		$visited = [];
		while (count($pending) > 0)
		{
			$current = array_pop($pending);
			if (!isset($visited[$current]))
			{
				$visited[$current] = true;
				if (isset($this->children[$current]))
					$pending = array_merge($pending, $this->children[$current]);
				if (isset($this->members[$current]))
					$pending = array_merge($pending, $this->members[$current]);
			}
		}
		unset($visited[$placeId]);
		$ids = array_keys($visited);
		sort($ids);
		return $ids;
	}

	/** El propio lugar o el que lo contiene en ese nivel. */
	private function Ancestor(int $placeId, string $levelSlug) : ?int
	{
		$current = $placeId;
		while ($current !== null)
		{
			if ($this->places[$current]['LevelSlug'] === $levelSlug)
				return $current;
			$parent = $this->places[$current]['ParentId'];
			$current = null;
			if ($parent !== null && isset($this->places[intval($parent)]))
				$current = intval($parent);
		}
		if (isset($this->containers[$placeId]))
		{
			foreach ($this->containers[$placeId] as $containerId)
			{
				if ($this->places[$containerId]['LevelSlug'] === $levelSlug)
					return $containerId;
			}
		}
		return null;
	}

	private function CityOf(int $placeId) : ?int
	{
		$province = $this->ProvinceCodes($placeId)[0];
		if ($this->definiciones->CiudadAutonoma($province) !== null)
			return null;
		$city = $this->Ancestor($placeId, self::LOCALITIES);
		if ($city === null)
			return null;
		return intval($this->places[$city]['ItemId']);
	}

	private function ContainedPlaces(int $placeId, int $levelId) : array
	{
		$found = [];
		foreach ($this->Descendants($placeId) as $descendantId)
		{
			if (intval($this->places[$descendantId]['LevelId']) === $levelId)
				$found[] = $descendantId;
		}
		return $found;
	}

	private function Load(array $placeIds) : void
	{
		Profiling::BeginTimer();
		$missing = [];
		foreach ($placeIds as $placeId)
		{
			if (!isset($this->built[$placeId]))
				$missing[] = $placeId;
		}
		if (count($missing) === 0)
		{
			Profiling::EndTimer();
			return;
		}

		$values = $this->ReadValues($missing);
		$comparable = $this->model->ComparableFlags($missing);
		$extra = $this->ReadExtraData($missing);
		foreach ($missing as $placeId)
		{
			$placeValues = [];
			if (isset($values[$placeId]))
				$placeValues = $values[$placeId];
			$placeComparable = [];
			if (isset($comparable[$placeId]))
				$placeComparable = $comparable[$placeId];
			$this->built[$placeId] = $this->Build($placeId, $placeValues, $placeComparable);
			if (isset($extra[$placeId]))
				$this->built[$placeId] = array_merge($this->built[$placeId], $extra[$placeId]);
		}
		// Las partes se completan después: cargarlas requiere que el lugar ya esté armado.
		$this->CompleteParts($missing);
		Profiling::EndTimer();
	}

	/** @return array [lugar][categoría][edición] => [cantidad, base] */
	private function ReadValues(array $placeIds) : array
	{
		$categoryIds = array_values(array_merge($this->categories, $this->setCategories));
		foreach ($this->definiciones->indicadores as $indicador)
		{
			if ($indicador['categoria'] !== null)
				$categoryIds[] = intval($indicador['categoria']);
		}
		$values = [];
		foreach ($this->model->Values($placeIds, array_values(array_unique($categoryIds))) as $row)
		{
			$values[$row['PlaceId']][$row['CategoryId']][(string) $row['Edition']] = [self::Number($row['Value']),
				self::Number($row['Total'])];
		}
		return $values;
	}

	private static function Number(mixed $value) : int|float|null
	{
		if ($value === null)
			return null;
		$number = floatval($value);
		if ($number === round($number))
			return intval($number);
		return $number;
	}

	private function ReadExtraData(array $placeIds) : array
	{
		Profiling::BeginTimer();
		$data = [];
		foreach ($this->model->ExtraData($placeIds) as $row)
			$data[intval($row['PlaceId'])] = json_decode(gzdecode($row['Data']), true, 512, JSON_THROW_ON_ERROR);
		Profiling::EndTimer();
		return $data;
	}

	private function Build(int $placeId, array $values, array $comparable) : array
	{
		$place = $this->places[$placeId];
		$provinces = $this->ProvinceCodes($placeId);
		$lugar = [
			'id' => intval($place['ItemId']), 'nombre' => $this->NameOf($place), 'provincia' => $provinces[0],
			'provincias' => $provinces, 'ciudad' => null, 'superficie' => round(floatval($place['Area']) / self::AREA_UNIT, 3),
			'poblacion' => $this->Quantities($values, $this->categories['poblacion']),
			'hogares' => $this->Quantities($values, $this->categories['hogares']),
			'comparable' => $comparable, 'indicadores' => $this->IndicatorsOf($values), 'clima' => null,
			'conteos' => $this->CountsOf($values), 'partes' => [],
		];
		$city = $this->CityOf($placeId);
		if ($city !== null)
			$lugar['ciudad'] = $city;
		return $lugar;
	}

	private function NameOf(array $place) : string
	{
		$name = trim($place['Caption']);
		if (isset(self::SHORT_NAMES[$name]))
			return self::SHORT_NAMES[$name];
		return $name;
	}

	private function Quantities(array $values, int $categoryId) : array
	{
		$quantities = [];
		if (isset($values[$categoryId]))
		{
			foreach ($values[$categoryId] as $edition => $value)
				$quantities[$edition] = $value[0];
		}
		return $quantities;
	}

	private function IndicatorsOf(array $values) : array
	{
		$series = [];
		foreach ($this->definiciones->indicadores as $clave => $indicador)
		{
			$categoryId = $indicador['categoria'];
			if ($categoryId !== null && isset($values[$categoryId]))
				$series[$clave] = $values[$categoryId];
		}
		foreach ($this->definiciones->indicadores as $clave => $indicador)
		{
			if (isset($indicador['base_de'], $series[$clave]))
				$series[$clave] = $this->Rebased($series[$clave], $series, $indicador['base_de']);
			if (isset($indicador['calculo']))
			{
				$calculated = $this->Calculated($values, $indicador['calculo']);
				if (count($calculated) > 0)
					$series[$clave] = $calculated;
			}
		}
		return $series;
	}

	/** La base pasa a ser la cantidad de otro indicador: por ejemplo, los ocupados de una edad sobre todos los ocupados. */
	private function Rebased(array $serie, array $series, string $baseKey) : array
	{
		$result = [];
		foreach ($serie as $edition => $value)
		{
			if (isset($series[$baseKey][$edition]))
				$result[$edition] = [$value[0], $series[$baseKey][$edition][0]];
		}
		return $result;
	}

	/** Proporción entre conteos de establecimientos, del último padrón. */
	private function Calculated(array $values, array $calculation) : array
	{
		$quantity = 0;
		$base = 0;
		foreach ($calculation['cantidad'] as $conjunto)
			$quantity += $this->Count($values, $conjunto);
		foreach ($calculation['base'] as $conjunto)
			$base += $this->Count($values, $conjunto);
		if ($base === 0)
			return [];
		if (!empty($calculation['complemento']))
			$quantity = $base - $quantity;
		return [$this->AnioDeConjunto($calculation['base'][0]) => [$quantity, $base]];
	}

	private function Count(array $values, string $conjunto) : int
	{
		if (!isset($this->setCategories[$conjunto]) || count($this->EditionsOfSet($conjunto)) === 0)
			return 0;
		$categoryId = $this->setCategories[$conjunto];
		$edition = $this->AnioDeConjunto($conjunto);
		if (!isset($values[$categoryId][$edition]))
			return 0;
		return intval($values[$categoryId][$edition][0]);
	}

	/** Solo los conjuntos con fuente publicada; en ellos, la falta de dato es que no hay establecimientos. */
	private function CountsOf(array $values) : array
	{
		$counts = [];
		foreach (array_keys($this->setCategories) as $conjunto)
		{
			if (count($this->EditionsOfSet($conjunto)) > 0)
				$counts[$conjunto] = $this->Count($values, $conjunto);
		}
		return $counts;
	}

	/** Lee en una sola consulta las partes de todos los lugares: hacerlo de a uno demora al cargar muchos pares. */
	private function CompleteParts(array $placeIds) : void
	{
		Profiling::BeginTimer();
		$containedByPlace = [];
		$allContained = [];
		foreach ($placeIds as $placeId)
		{
			$containedByPlace[$placeId] = $this->ContainedPartsOf($placeId);
			foreach ($containedByPlace[$placeId] as $partId)
				$allContained[$partId] = $partId;
		}
		$sizes = $this->ReadSizes(array_values($allContained));
		foreach ($placeIds as $placeId)
		{
			$parts = [];
			foreach ($containedByPlace[$placeId] as $partId)
			{
				if (isset($sizes[$partId]) && $this->IsLargeEnough($sizes[$partId]))
					$parts[] = intval($this->places[$partId]['ItemId']);
			}
			$this->built[$placeId]['partes'] = $parts;
		}
		Profiling::EndTimer();
	}

	private function ContainedPartsOf(int $placeId) : array
	{
		$lugar = $this->built[$placeId];
		$tipo = $this->TypeOf($lugar['id']);
		if ($tipo === null)
			return [];
		$definicion = $this->definiciones->Delimitacion($tipo, $lugar['provincia']);
		if ($definicion['partes'] === null || !isset($this->definiciones->delimitaciones[$definicion['partes']['tipo']]))
			return [];
		$partType = $definicion['partes']['tipo'];
		return $this->ContainedPlaces($placeId, $this->definiciones->delimitaciones[$partType]['nivel']);
	}

	/** Población y hogares de los lugares: [lugar][categoría][edición] => [cantidad, base] */
	private function ReadSizes(array $placeIds) : array
	{
		$sizes = [];
		foreach ($this->model->Values($placeIds, [$this->categories['poblacion'], $this->categories['hogares']]) as $row)
		{
			$sizes[$row['PlaceId']][$row['CategoryId']][(string) $row['Edition']] = [self::Number($row['Value']),
				self::Number($row['Total'])];
		}
		return $sizes;
	}

	private function IsLargeEnough(array $values) : bool
	{
		$anio = $this->AnioActual();
		$population = $this->Quantities($values, $this->categories['poblacion']);
		$households = $this->Quantities($values, $this->categories['hogares']);
		return isset($population[$anio], $households[$anio]) && $population[$anio] >= self::MINIMUM_POPULATION
			&& $households[$anio] >= self::MINIMUM_HOUSEHOLDS;
	}

	public function Censos(): array
	{
		if ($this->censuses === null)
		{
			$this->censuses = [];
			foreach ($this->model->EditionsOfMeasure('poblacion') as $row)
			{
				$date = new \DateTimeImmutable($row['Date']);
				$moment = intval($date->format('Y')) + intval($date->format('z')) / 365;
				$this->censuses[$row['Edition']] = round($moment, 2);
			}
		}
		return $this->censuses;
	}

	private function EditionsOfSet(string $conjunto) : array
	{
		if (!isset($this->setEditions[$conjunto]))
			$this->setEditions[$conjunto] = array_column($this->model->EditionsOfMeasure($conjunto), 'Edition');
		return $this->setEditions[$conjunto];
	}

	public function AnioDeConjunto(string $conjunto): string
	{
		$editions = $this->EditionsOfSet($conjunto);
		if (count($editions) === 0)
			return '';
		return (string) end($editions);
	}

	public function FuenteCensal(): string
	{
		$institution = $this->model->SourceInstitution('poblacion', $this->AnioActual());
		if ($institution === null)
			return 'censos nacionales';
		return $institution . ', censos nacionales';
	}

	public function FuenteDeConjunto(string $conjunto): string
	{
		$edition = $this->AnioDeConjunto($conjunto);
		$institution = $this->model->SourceInstitution($conjunto, $edition);
		if ($institution === null)
			return $edition;
		return $institution . ', ' . $edition;
	}

	/** Las fuentes del clima y el relieve se cargan junto con sus datos, en el registro del país. */
	public function FuenteFisica(string $medida): string
	{
		$country = $this->Pais();
		$kind = 'clima';
		if ($medida === 'altitud' || $medida === 'desnivel')
			$kind = 'altitud';
		if (!isset($country['fuentes'][$kind]))
			throw new InvalidArgumentException('Falta la fuente de «' . $kind . '» en los datos del país.');
		return $country['fuentes'][$kind];
	}

	public function Geometria(string $tipo, string $id): array
	{
		Profiling::BeginTimer();
		$itemId = intval($id);
		if (!isset($this->geometries[$itemId]))
		{
			$lugar = $this->Obtener($tipo, $id);
			$centroid = $this->model->Centroids([$itemId]);
			$center = [0, 0];
			if (count($centroid) > 0)
				$center = [round(floatval($centroid[0]['X']), 4), round(floatval($centroid[0]['Y']), 4)];
			$this->geometries[$itemId] = ['anillos' => $this->Contorno($tipo, $id), 'centro' => $center,
				'vecinos' => $this->NeighborRings($tipo, $lugar, $center)];
		}
		$result = $this->geometries[$itemId];
		Profiling::EndTimer();
		return $result;
	}

	public function Contorno(string $tipo, string $id): array
	{
		Profiling::BeginTimer();
		$itemId = intval($id);
		if (!isset($this->outlines[$itemId]))
		{
			$outline = [];
			$wkt = $this->model->Geometry($itemId, 'r1');
			if ($wkt !== null)
				$outline = Rings::FromWkt($wkt, self::OUTLINE_DETAIL);
			$this->outlines[$itemId] = $outline;
		}
		$result = $this->outlines[$itemId];
		Profiling::EndTimer();
		return $result;
	}

	public function Puntos(string $tipo, string $id): array
	{
		Profiling::BeginTimer();
		$itemId = intval($id);
		if (!isset($this->points[$itemId]))
			$this->points[$itemId] = $this->PointsOf($this->Obtener($tipo, $id));
		$result = $this->points[$itemId];
		Profiling::EndTimer();
		return $result;
	}

	private function NeighborRings(string $tipo, array $lugar, array $center) : array
	{
		$itemIds = [];
		foreach ($this->Pares($tipo, $lugar) as $peer)
		{
			if ($peer['id'] !== $lugar['id'])
				$itemIds[] = $peer['id'];
		}
		$distances = [];
		foreach ($this->model->Centroids($itemIds) as $row)
			$distances[intval($row['ItemId'])] = hypot(floatval($row['X']) - $center[0], floatval($row['Y']) - $center[1]);
		asort($distances);
		$closest = array_slice(array_keys($distances), 0, self::NEIGHBORS);

		$rings = [];
		foreach ($this->model->Geometries($closest, 'r3') as $row)
		{
			if ($row['Wkt'] !== null)
				$rings[] = Rings::FromWkt($row['Wkt'], self::NEIGHBOR_DETAIL);
		}
		return $rings;
	}

	/** Ubicaciones de los establecimientos del lugar, por conjunto. Se muestrean cuando son demasiadas. */
	private function PointsOf(array $lugar) : array
	{
		$placeId = $this->PlaceId($lugar['id']);
		$regionId = intval($this->places[$placeId]['RegionId']);
		$points = [];
		foreach ($lugar['conteos'] as $conjunto => $count)
		{
			$points[$conjunto] = [];
			if ($count > 0)
			{
				foreach ($this->PointSources($conjunto) as $source)
				{
					foreach ($this->model->Points($source['Table'], $source['Term'], $regionId, $lugar['id']) as $row)
						$points[$conjunto][] = [round(floatval($row['X']), 4), round(floatval($row['Y']), 4)];
				}
				$points[$conjunto] = self::Sampled($points[$conjunto]);
			}
		}
		return $points;
	}

	private function PointSources(string $conjunto) : array
	{
		if (count($this->pointSources) === 0)
		{
			foreach ((new PlaceCalculationModel())->ConfirmedSources() as $source)
			{
				if ($source['Kind'] === 'C' && $source['Edition'] === $this->AnioDeConjunto($source['MeasureKey']))
				{
					if (preg_match('/^\w+(\.\w+)?$/', $source['DatasetTable']) !== 1)
						throw new \RuntimeException('El nombre de la tabla del dataset no es válido: ' . $source['DatasetTable']);
					$valueLabelId = null;
					if ($source['ValueLabelId'] !== null)
						$valueLabelId = intval($source['ValueLabelId']);
					$this->pointSources[$source['MeasureKey']][$source['DatasetTable']] = [
						'Table' => $source['DatasetTable'] . '_snapshot',
						'Term' => ['VariableId' => intval($source['VariableId']), 'ValueLabelId' => $valueLabelId]];
				}
			}
		}
		if (!isset($this->pointSources[$conjunto]))
			return [];
		return $this->pointSources[$conjunto];
	}

	/** Muestra pareja y reproducible: el mismo lugar dibuja siempre los mismos puntos. */
	private static function Sampled(array $points) : array
	{
		if (count($points) <= self::MAXIMUM_POINTS)
			return $points;
		$step = count($points) / self::MAXIMUM_POINTS;
		$sampled = [];
		for ($i = 0; $i < self::MAXIMUM_POINTS; $i++)
			$sampled[] = $points[intval($i * $step)];
		return $sampled;
	}
}
