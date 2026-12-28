<?php

namespace helena\services\content\calculation;

use helena\classes\App;
use helena\classes\Python;
use minga\framework\IO;
use minga\framework\Profiling;

/** Siluetas y vecinos de los lugares, por lotes de un mismo nivel. */
class OutlineCalculator
{
	private const BATCH_SIZE = 200;

	/** Lotes a calcular: nivel y lugares. */
	public function Batches() : array
	{
		Profiling::BeginTimer();
		$batches = [];
		$levels = App::Db()->fetchAll("SELECT cpl_id FROM content_place_level WHERE cpl_is_enabled = 1 ORDER BY cpl_order");
		foreach ($levels as $level)
		{
			$items = App::Db()->fetchAllColumn("SELECT cpc_clipping_region_item_id FROM content_place
				WHERE cpc_place_level_id = ? AND cpc_has_page = 1 ORDER BY cpc_id", [$level['cpl_id']]);
			foreach (array_chunk($items, self::BATCH_SIZE) as $chunk)
				$batches[] = ['LevelId' => intval($level['cpl_id']), 'ItemIds' => array_map('intval', $chunk)];
		}
		Profiling::EndTimer();
		return $batches;
	}

	public function Calculate(array $batch) : void
	{
		Profiling::BeginTimer();
		$level = App::Db()->fetchAssoc("SELECT cpl_id, cpl_is_country, cpl_is_grouping, cpl_order FROM content_place_level
			WHERE cpl_id = ?", [$batch['LevelId']]);
		$isCountry = intval($level['cpl_is_country']) === 1;

		$neighborLevelId = intval($level['cpl_id']);
		// El país se dibuja con sus partes y las regiones sobre las provincias, no sobre otras regiones.
		if ($isCountry || intval($level['cpl_is_grouping']) === 1)
			$neighborLevelId = $this->FirstNonGroupingChild($this->CountryLevelId());
		$neighborIds = $this->ItemsWithPage($neighborLevelId);

		$backgroundIds = [];
		$backgroundLevelId = $this->BackgroundLevelId();
		if ($backgroundLevelId !== null && $this->LevelOrder($backgroundLevelId) < intval($level['cpl_order'])
			&& intval($level['cpl_is_grouping']) === 0)
			$backgroundIds = $this->ItemsWithPage($backgroundLevelId);

		$input = IO::GetTempFilename();
		$output = IO::GetTempFilename();
		IO::WriteJson($input, [
			'targets' => $batch['ItemIds'], 'neighbor_ids' => $neighborIds, 'background_ids' => $backgroundIds,
			'shapes' => $this->Shapes(array_merge($batch['ItemIds'], $neighborIds, $backgroundIds)),
			'is_country' => $isCountry,
		]);
		Python::Execute('content/place_outlines.py', [$input, $output]);
		$result = IO::ReadJson($output);
		IO::Delete($input);
		IO::Delete($output);

		foreach ($result as $itemId => $outline)
		{
			$silhouette = ['outline' => $outline['outline'], 'neighbors' => $outline['neighbors'], 'background' => $outline['background']];
			App::Db()->execute("UPDATE content_place SET cpc_outline = ?, cpc_neighbors = ? WHERE cpc_clipping_region_item_id = ?",
				[json_encode($silhouette), json_encode($outline['closest']), $itemId]);
		}
		Profiling::EndTimer();
	}

	private function CountryLevelId() : ?int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarIntNullable("SELECT cpl_id FROM content_place_level WHERE cpl_is_country = 1 LIMIT 1");
		Profiling::EndTimer();
		return $result;
	}

	private function FirstNonGroupingChild(?int $levelId) : ?int
	{
		Profiling::BeginTimer();
		if ($levelId === null)
		{
			Profiling::EndTimer();
			return null;
		}
		$result = App::Db()->fetchScalarIntNullable("SELECT cpl_id FROM content_place_level_child
			JOIN content_place_level ON cpl_id = cph_child_place_level_id
			WHERE cph_place_level_id = ? AND cpl_is_grouping = 0 AND cpl_is_enabled = 1 ORDER BY cph_order LIMIT 1", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	/** El fondo de las siluetas chicas es el segundo escalón bajo el país (departamentos). */
	private function BackgroundLevelId() : ?int
	{
		return $this->FirstNonGroupingChild($this->FirstNonGroupingChild($this->CountryLevelId()));
	}

	private function LevelOrder(int $levelId) : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT cpl_order FROM content_place_level WHERE cpl_id = ?", [$levelId]);
		Profiling::EndTimer();
		return $result;
	}

	private function ItemsWithPage(?int $levelId) : array
	{
		Profiling::BeginTimer();
		$items = App::Db()->fetchAllColumn("SELECT cpc_clipping_region_item_id FROM content_place
			WHERE cpc_place_level_id = ? AND cpc_has_page = 1", [intval($levelId)]);
		$result = array_map('intval', $items);
		Profiling::EndTimer();
		return $result;
	}

	private function Shapes(array $itemIds) : array
	{
		Profiling::BeginTimer();
		$shapes = [];
		foreach (array_chunk(array_values(array_unique($itemIds)), 500) as $chunk)
		{
			$placeholders = implode(',', array_fill(0, count($chunk), '?'));
			$rows = App::Db()->fetchAll("SELECT cli_id, ST_AsText(cli_geometry_r2) AS Wkt FROM clipping_region_item
				WHERE cli_id IN ($placeholders)", $chunk);
			foreach ($rows as $row)
				$shapes[$row['cli_id']] = $row['Wkt'];
		}
		Profiling::EndTimer();
		return $shapes;
	}
}
