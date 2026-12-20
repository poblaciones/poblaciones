<?php

namespace helena\services\backoffice\summarize;

use helena\classes\App;
use helena\classes\spss\Alignment;
use helena\classes\spss\Format;
use helena\classes\spss\Measurement;
use helena\entities\backoffice as entities;
use helena\services\backoffice\DatasetService;
use helena\services\backoffice\cloning\RowDuplicator;
use helena\services\backoffice\import\DatasetColumns;
use helena\services\backoffice\import\DatasetTable;
use helena\services\backoffice\import\FileTableHeader;
use helena\services\backoffice\publish\WorkFlags;
use minga\framework\Profiling;
use minga\framework\PublicException;

class DatasetSummarizer
{
	const CODE_FIELD = 'dt_col1';
	const CODE_VARIABLE = 'codigo';
	const CODE_CAPTION = 'Código';
	const CODE_SQL_TYPE = 'VARCHAR(100)';
	const SUM_SQL_TYPE = 'NUMERIC(28,8)';
	const QUANTITY_VARIABLE = 'n';
	const QUANTITY_CAPTION = 'Cantidad';
	const QUANTITY_SQL_TYPE = 'BIGINT';
	const PAGE_SIZE = 5000;


	private $state;

	public function __construct($state = null)
	{
		$this->state = $state;
	}

	public static function ParseColumnIds($csv)
	{
		$ids = [];
		if (trim($csv) === '')
		{
			return $ids;
		}
		foreach (explode(',', $csv) as $text)
		{
			$id = intval(trim($text));
			if ($id <= 0)
				throw new PublicException('La lista de variables a sumarizar no es válida.');
			$ids[$id] = $id;
		}
		return array_values($ids);
	}

	// Los datasets de ubicaciones o formas no tienen un nivel superior equivalente: se guarda cuántos registros agrupa cada fila.
	public static function HasQuantityColumn($source)
	{
		return $source->getType() !== 'D';
	}

	public function ValidateRequest($datasetId, array $sumColumnIds, $geographyId, $includeQuantity)
	{
		$source = $this->LoadSourceDataset($datasetId);
		if ($source->getTable() === null)
			throw new PublicException('El dataset no tiene datos para sumarizar.');
		$columns = $this->IndexColumnsById($datasetId);
		if (sizeof($sumColumnIds) === 0 && !($includeQuantity && self::HasQuantityColumn($source)))
			throw new PublicException('Debe indicar al menos una variable a sumarizar.');
		foreach ($sumColumnIds as $columnId)
		{
			$this->ValidateSumColumn($columns, $columnId);
		}
		$grouping = new SummarizeGrouping($source, $this->LoadGeography($geographyId));
		$grouping->Validate();
	}

	public function CreateDataset()
	{
		Profiling::BeginTimer();
		$source = $this->LoadSourceDataset($this->state->Get('datasetId'));
		$columns = $this->IndexColumnsById($source->getId());
		$sumColumns = [];
		foreach ($this->state->Get('sumColumnIds') as $columnId)
		{
			$sumColumns[] = $columns[$columnId];
		}
		$workId = $source->getWork()->getId();
		$name = $this->ResolveName($source, $workId);

		$hasQuantity = self::HasQuantityColumn($source) && intval($this->state->Get('includeQuantity')) === 1;
		$headers = $this->BuildHeaders($sumColumns, $hasQuantity);
		$datasetService = new DatasetService();
		$target = $datasetService->Create($workId, $name);
		$datasetTable = new DatasetTable();
		$tableName = $datasetTable->CreateTable($headers);
		$datasetColumns = new DatasetColumns($headers);
		$datasetColumns->InsertColumnDescriptions($target->getId());
		$this->CopyColumnCaptions($target->getId(), $sumColumns, $headers, $hasQuantity);

		$this->state->Set('targetDatasetId', $target->getId());
		$this->state->Set('targetTable', $tableName);
		$this->state->Set('sumFields', $this->BuildSumFieldPairs($sumColumns, $headers));
		$this->state->Set('quantityField', '');
		if ($hasQuantity)
		{
			$this->state->Set('quantityField', $headers[sizeof($headers) - 1]->GetField());
		}
		$this->state->Set('sourceRows', App::Db()->fetchScalarInt("SELECT COUNT(*) FROM " . $source->getTable() . " WHERE ommit = 0"));
		Profiling::EndTimer();
	}

	public function NeedsLocating()
	{
		return !$this->CreateGrouping()->IsByCodes();
	}

	// Ubica una página de filas en la geografía destino. Mismo paginado que GeoreferenceService::LoopStep:
	// el tramo es el desplazamiento en filas y el total de tramos, la cantidad de filas.
	// Devuelve true cuando se ubicaron todas.
	public function LocateRows()
	{
		Profiling::BeginTimer();
		$grouping = $this->CreateGrouping();
		$slice = $this->state->Slice();
		if ($slice == 0)
		{
			$grouping->CreateItemsTable();
			$this->state->SetTotalSlices($grouping->CountRows());
		}
		$totalRows = $this->state->GetTotalSlices();
		$done = $grouping->LocatePage($slice, self::PAGE_SIZE, $totalRows);
		if (!$done)
		{
			$this->state->SetSlice(min($totalRows, $slice + self::PAGE_SIZE));
		}
		Profiling::EndTimer();
		return $done;
	}

	public function AggregateRows()
	{
		Profiling::BeginTimer();
		$grouping = $this->CreateGrouping();
		$this->state->Set('matchedRows', App::Db()->fetchScalarInt("SELECT COUNT(*)" . $grouping->GetGroupedSourceSql()));
		App::Db()->exec($this->BuildAggregateInsert($grouping));
		App::Db()->markTableUpdate($this->state->Get('targetTable'));
		Profiling::EndTimer();
	}

	private function CreateGrouping()
	{
		$source = $this->LoadSourceDataset($this->state->Get('datasetId'));
		$grouping = new SummarizeGrouping($source, $this->LoadGeography($this->state->Get('geographyId')));
		$grouping->Validate();
		return $grouping;
	}

	public function PublishTable()
	{
		Profiling::BeginTimer();
		$targetDatasetId = $this->state->Get('targetDatasetId');
		$targetTable = $this->state->Get('targetTable');
		$groups = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM " . $targetTable);
		if ($groups === 0)
			throw new PublicException('Ninguna fila del dataset pudo asignarse a un ítem de la geografía seleccionada.');
		$matched = $this->state->Get('matchedRows');

		$grouping = $this->CreateGrouping();
		$grouping->DropItemsTable();
		$source = $this->LoadSourceDataset($this->state->Get('datasetId'));
		$datasetTable = new DatasetTable();
		$datasetTable->PromoteFromTemp($targetTable);
		$tableName = DatasetTable::GetNonTemporaryName($targetTable);
		App::Db()->exec("UPDATE draft_dataset SET dat_table = ? WHERE dat_id = ?", array($tableName, $targetDatasetId));
		App::Db()->markTableUpdate('draft_dataset');
		WorkFlags::SetDatasetDataChanged($source->getWork()->getId());

		$result = array('datasetId' => $targetDatasetId, 'groups' => $groups,
										'codeColumnId' => $this->FindColumnId($targetDatasetId, self::CODE_FIELD),
										'quantityColumnId' => 0,
										'rowsWithoutCode' => $this->state->Get('sourceRows') - $matched);
		if ($this->state->Get('quantityField') !== '')
		{
			$result['quantityColumnId'] = $this->FindColumnId($targetDatasetId, $this->state->Get('quantityField'));
		}
		Profiling::EndTimer();
		return $result;
	}

	private function BuildAggregateInsert($grouping)
	{
		$code = $grouping->GetCodeSql();
		$targetFields = 'r, ' . self::CODE_FIELD;
		$selectFields = 'MAX(FLOOR(RAND() * 1000000)), ' . $code;
		foreach ($this->state->Get('sumFields') as $pair)
		{
			$targetFields .= ', ' . $pair['target'];
			$selectFields .= ', SUM(' . SummarizeGrouping::SOURCE_ALIAS . '.' . $pair['source'] . ')';
		}
		$quantityField = $this->state->Get('quantityField');
		if ($quantityField !== '')
		{
			$targetFields .= ', ' . $quantityField;
			$selectFields .= ', COUNT(*)';
		}
		return "INSERT INTO " . $this->state->Get('targetTable') . " (" . $targetFields . ") SELECT " . $selectFields .
					$grouping->GetGroupedSourceSql() . " GROUP BY " . $code;
	}

	private function FindColumnId($datasetId, $field)
	{
		return App::Db()->fetchScalarInt("SELECT dco_id FROM draft_dataset_column WHERE dco_dataset_id = ? AND dco_field = ?",
																			array($datasetId, $field));
	}

	private function LoadSourceDataset($datasetId)
	{
		$dataset = App::Orm()->find(entities\DraftDataset::class, $datasetId);
		if ($dataset === null)
			throw new PublicException('Dataset no encontrado.');
		return $dataset;
	}

	private function LoadGeography($geographyId)
	{
		$geography = App::Orm()->find(entities\Geography::class, $geographyId);
		if ($geography === null)
			throw new PublicException('La geografía indicada no existe.');
		return $geography;
	}

	private function IndexColumnsById($datasetId)
	{
		$columns = App::Orm()->findManyByProperty(entities\DraftDatasetColumn::class, 'Dataset.Id', $datasetId);
		$ret = [];
		foreach ($columns as $column)
		{
			$ret[$column->getId()] = $column;
		}
		return $ret;
	}

	private function ValidateSumColumn($columns, $columnId)
	{
		if (!array_key_exists($columnId, $columns))
			throw new PublicException('Una de las variables a sumarizar no pertenece al dataset.');
		$column = $columns[$columnId];
		if ($column->getFormat() !== Format::F)
			throw new PublicException("La variable '" . $column->getVariable() . "' no es numérica y no puede sumarizarse.");
	}

	private function ResolveName($source, $workId)
	{
		$targetGeography = $this->LoadGeography($this->state->Get('geographyId'));
		$sourceLevelCaption = null;
		if ($source->getType() === 'D' && $source->getGeography() !== null)
			$sourceLevelCaption = $source->getGeography()->getCaption();
		$name = SummarizeNaming::BuildName($source->getCaption(), $sourceLevelCaption, $targetGeography->getCaption());
		return RowDuplicator::ResolveNewName($name, 'draft_dataset', $workId, 'dat_work_id', 'dat_caption', true, SummarizeNaming::MAX_CAPTION_LENGTH);
	}

	private function BuildHeaders($sumColumns, $hasQuantity)
	{
		$taken = [];
		foreach ($sumColumns as $column)
		{
			$taken[] = mb_strtolower($column->getVariable());
		}
		$codeVariable = $this->ResolveUniqueName(self::CODE_VARIABLE, $taken);
		$taken[] = $codeVariable;
		$headers = [];
		$headers[] = new FileTableHeader($codeVariable, self::CODE_FIELD, self::CODE_SQL_TYPE, Format::A, 100, 12,
											self::CODE_CAPTION, Measurement::Nominal, Alignment::Left, 0);
		$position = 2;
		foreach ($sumColumns as $column)
		{
			$headers[] = $this->CreateSumHeader($column, 'dt_col' . $position);
			$position++;
		}
		if ($hasQuantity)
		{
			$headers[] = new FileTableHeader($this->ResolveUniqueName(self::QUANTITY_VARIABLE, $taken), 'dt_col' . $position,
											self::QUANTITY_SQL_TYPE, Format::F, 10, 10, self::QUANTITY_CAPTION,
											Measurement::Scale, Alignment::Right, 0);
		}
		return $headers;
	}

	private function ResolveUniqueName($base, $taken)
	{
		$name = $base;
		$suffix = 1;
		while (in_array($name, $taken, true))
		{
			$name = $base . '_' . $suffix;
			$suffix++;
		}
		return $name;
	}

	private function CreateSumHeader($column, $field)
	{
		$label = $column->getLabel();
		if ($label === null)
		{
			$label = '';
		}
		return new FileTableHeader($column->getVariable(), $field, self::SUM_SQL_TYPE, $column->getFormat(), $column->getFieldWidth(),
											$column->getColumnWidth(), $label, $column->getMeasure(), $column->getAlignment(), $column->getDecimals());
	}

	private function BuildSumFieldPairs($sumColumns, $headers)
	{
		$pairs = [];
		foreach ($sumColumns as $index => $column)
		{
			$pairs[] = array('source' => $column->getField(), 'target' => $headers[$index + 1]->GetField());
		}
		return $pairs;
	}

	private function CopyColumnCaptions($targetDatasetId, $sumColumns, $headers, $hasQuantity)
	{
		$sql = "UPDATE draft_dataset_column SET dco_caption = ? WHERE dco_dataset_id = ? AND dco_field = ?";
		App::Db()->exec($sql, array(self::CODE_CAPTION, $targetDatasetId, self::CODE_FIELD));
		foreach ($sumColumns as $index => $column)
		{
			App::Db()->exec($sql, array($column->getCaption(), $targetDatasetId, $headers[$index + 1]->GetField()));
		}
		if ($hasQuantity)
		{
			App::Db()->exec($sql, array(self::QUANTITY_CAPTION, $targetDatasetId, $headers[sizeof($headers) - 1]->GetField()));
		}
		App::Db()->markTableUpdate('draft_dataset_column');
	}
}
