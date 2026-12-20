<?php

namespace helena\services\backoffice\summarize;

use helena\classes\App;
use minga\framework\PublicException;

// Resuelve a qué ítem de la geografía destino pertenece cada fila del dataset de origen.
// Por códigos se sube por la jerarquía de ítems. Por ubicaciones o formas se ubica cada fila con la misma
// consulta y el mismo paginado que la georreferenciación, y el resultado se guarda en una tabla auxiliar
// (como la de errores de la georreferenciación) para agrupar después uniendo por clave.
class SummarizeGrouping
{
	const SOURCE_ALIAS = 's';
	const ITEMS_TABLE_SUFFIX = '_summarize';

	private $source;
	private $targetGeography;
	private $levelsUp = 0;

	public function __construct($source, $targetGeography)
	{
		$this->source = $source;
		$this->targetGeography = $targetGeography;
	}

	public function Validate()
	{
		if ($this->source->getGeocoded() !== true)
			throw new PublicException('El dataset debe estar georreferenciado para poder sumarizarse.');
		if ($this->IsByCodes())
		{
			$this->levelsUp = $this->CountLevelsUp();
		}
		if ($this->source->getType() === 'L')
		{
			$this->GetLatLonFields();
		}
	}

	public function IsByCodes()
	{
		return $this->source->getType() === 'D';
	}

	public function ItemsTable()
	{
		return $this->source->getTable() . self::ITEMS_TABLE_SUFFIX;
	}

	public function CreateItemsTable()
	{
		App::Db()->dropTable($this->ItemsTable());
		App::Db()->execDDL("CREATE TABLE " . $this->ItemsTable() . " (row_id INT NOT NULL, geography_item_id INT NULL, PRIMARY KEY (row_id))");
	}

	public function DropItemsTable()
	{
		App::Db()->dropTable($this->ItemsTable());
	}

	public function CountRows()
	{
		return App::Db()->fetchScalarInt("SELECT COUNT(*) FROM " . $this->source->getTable() . " WHERE ommit = 0");
	}

	// Ubica una página de filas. Misma forma que GeoreferenceBase::ExecuteValidate: la función se evalúa
	// una vez por fila de la página. Devuelve true cuando se procesaron todas.
	public function LocatePage($from, $pageSize, $totalRows)
	{
		$table = $this->source->getTable();
		$sql = "INSERT INTO " . $this->ItemsTable() . " (row_id, geography_item_id) SELECT id, " . $this->GetPointMatchSql() .
					" FROM (SELECT * FROM " . $table . " WHERE ommit = 0 ORDER BY id LIMIT " . $from . ", " . $pageSize . ") AS t";
		App::Db()->exec($sql);
		return $from + $pageSize >= $totalRows;
	}

	// FROM ... WHERE con las filas que pertenecen a algún ítem de la geografía destino. Todas las uniones son por clave.
	public function GetGroupedSourceSql()
	{
		$s = self::SOURCE_ALIAS;
		if ($this->IsByCodes())
		{
			$sql = " FROM " . $this->source->getTable() . " " . $s . " JOIN geography_item i0 ON i0.gei_id = " . $s . ".geography_item_id";
			for ($level = 1; $level <= $this->levelsUp; $level++)
			{
				$sql .= " JOIN geography_item i" . $level . " ON i" . $level . ".gei_id = i" . ($level - 1) . ".gei_parent_id";
			}
			return $sql . " WHERE " . $s . ".ommit = 0";
		}
		return " FROM " . $this->source->getTable() . " " . $s .
					" JOIN " . $this->ItemsTable() . " w ON w.row_id = " . $s . ".id" .
					" JOIN geography_item gt ON gt.gei_id = w.geography_item_id WHERE " . $s . ".ommit = 0";
	}

	public function GetCodeSql()
	{
		if ($this->IsByCodes())
		{
			return 'i' . $this->levelsUp . '.gei_code';
		}
		return 'gt.gei_code';
	}

	private function CountLevelsUp()
	{
		$levels = 0;
		$current = $this->source->getGeography();
		while ($current !== null && $current->getId() !== $this->targetGeography->getId())
		{
			$current = $current->getParent();
			$levels++;
		}
		if ($current === null || $levels === 0)
			throw new PublicException('La geografía seleccionada no es un nivel superior de la geografía del dataset.');
		return $levels;
	}

	// Copia de GeoreferenceByLatLon::MatchSql y GeoreferenceByShapes::MatchSql, sobre la tabla de la página (alias t).
	private function GetPointMatchSql()
	{
		$geographyId = $this->targetGeography->getId();
		if ($this->source->getType() === 'L')
		{
			$fields = $this->GetLatLonFields();
			$lat = "DmsToDecimal(" . $fields['lat'] . ")";
			$lon = "DmsToDecimal(" . $fields['lon'] . ")";
			return "IFNULL(GetGeographyByPoint(" . $geographyId . ", POINT(" . $lon . ", " . $lat . ")),
								GetGeographyByPoint(" . $geographyId . ", POINT(" . $lon . " + 0.001, " . $lat . ")))";
		}
		return "IFNULL(GetGeographyByPoint(" . $geographyId . ", centroid),
							GetGeographyByPoint(" . $geographyId . ", POINT(ST_X(centroid) + 0.001, ST_Y(centroid))))";
	}

	private function GetLatLonFields()
	{
		$lat = $this->source->getLatitudeColumn();
		$lon = $this->source->getLongitudeColumn();
		if ($lat === null || $lon === null)
			throw new PublicException('El dataset no conserva las variables de latitud y longitud con las que fue georreferenciado. Vuelva a georreferenciarlo e intente nuevamente.');
		return array('lat' => $lat->getField(), 'lon' => $lon->getField());
	}
}
