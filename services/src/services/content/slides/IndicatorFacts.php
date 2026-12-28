<?php

namespace helena\services\content\slides;

/** Lo que el generador sabe de una variable publicada. No depende de la base de datos. */
class IndicatorFacts
{
	public const DATASET_AREAS = 'D';
	public const DATASET_LOCATIONS = 'L';
	public const DATASET_SHAPES = 'S';

	public int $WorkId = 0;
	public int $MetricId = 0;
	public string $MetricName = '';
	public int $VersionId = 0;
	public int $LevelId = 0;
	public int $VariableId = 0;
	public string $VariableName = '';
	public string $Edition = '';
	public string $DatasetType = self::DATASET_AREAS;
	public bool $IsNormalized = false;
	public float $Scale = 100;
	public bool $IsCategorical = false;
	public int $Decimals = 0;
	/** Totales del país: término de datos, término de normalización y cantidad de registros. */
	public float $Value = 0;
	public float $Base = 0;
	public int $Records = 0;
	/** @var array[] Caption, Color, Value, Records; en el orden de la simbología. */
	public array $Categories = [];
	/** @var array[] Id, Caption, Value, Base; Value es null si no hay datos (no es cero). */
	public array $Regions = [];
	/** @var array[] Name, Value: las demás variables del mismo nivel. */
	public array $Siblings = [];
	/** Edition, Value, Records, IsComparable de la edición anterior, o null. */
	public ?array $Previous = null;
	/** Caption, Count, Points: aglomerado con más ubicaciones, o null. */
	public ?array $Territory = null;
	/** Fila de content_variable_text, o null si no se confirmó cómo se dice. */
	public ?array $Text = null;

	public function HasText() : bool
	{
		return $this->Text !== null;
	}

	public function UnitPlural() : string
	{
		return $this->Text['cvx_unit_plural'];
	}

	public function UnitSingular() : string
	{
		return $this->Text['cvx_unit_singular'];
	}

	public function Scope() : string
	{
		return (string) $this->Text['cvx_scope'];
	}

	public function IsWeighted() : bool
	{
		return intval($this->Text['cvx_is_weighted']) === 1;
	}

	public function CountIsInformative() : bool
	{
		return intval($this->Text['cvx_count_is_informative']) === 1;
	}

	/** @return string[] categorías que reúnen a otras */
	public function GroupingLabels() : array
	{
		if ($this->Text['cvx_grouping_labels'] === null)
			return [];
		return json_decode($this->Text['cvx_grouping_labels'], true);
	}
}
