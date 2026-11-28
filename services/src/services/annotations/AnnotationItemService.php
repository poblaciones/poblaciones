<?php

namespace helena\services\annotations;

use helena\classes\annotations\AnnotationExporter;
use helena\classes\annotations\AnnotationBlockRules;
use helena\classes\annotations\AnnotationImporter;
use helena\classes\annotations\AnnotationItemData;
use helena\classes\annotations\AnnotationRoles;
use helena\classes\annotations\AnnotationTypes;
use helena\classes\App;
use helena\db\annotations\AnnotationBlockModel;
use helena\db\annotations\AnnotationItemModel;
use helena\db\annotations\AnnotationListModel;
use minga\framework\Profiling;
use minga\framework\PublicException;

class AnnotationItemService
{
	private AnnotationItemModel $items;
	private AnnotationBlockModel $blocks;
	private AnnotationListModel $lists;
	private AnnotationListService $listService;

	public function __construct()
	{
		$this->items = new AnnotationItemModel();
		$this->blocks = new AnnotationBlockModel();
		$this->lists = new AnnotationListModel();
		$this->listService = new AnnotationListService();
	}

	public function GetItems(int $listId, int $userId): array
	{
		Profiling::BeginTimer();
		$this->listService->RoleOrFail($listId, $userId);
		$items = $this->WithBlocksOfList($this->items->ItemsOfList($listId), $listId, $userId);
		Profiling::EndTimer();
		return $items;
	}

	// Los comentarios llevan sus bloques; en los demás tipos el comentario es el texto del elemento.
	private function WithBlocksOfList(array $items, int $listId, int $userId): array
	{
		$byItem = [];
		foreach ($this->blocks->BlocksOfList($listId) as $row)
		{
			$byItem[intval($row['ItemId'])][] = $this->BlockToClient($row, $userId);
		}
		foreach ($items as $index => $item)
		{
			if ($item['Type'] === AnnotationTypes::COMMENT)
			{
				$items[$index]['Blocks'] = $byItem[intval($item['Id'])] ?? [];
			}
		}
		return $items;
	}

	private function WithBlocks(array $item, int $userId): array
	{
		if ($item['Type'] !== AnnotationTypes::COMMENT)
			return $item;
		$item['Blocks'] = [];
		foreach ($this->blocks->BlocksOfItem(intval($item['Id'])) as $row)
		{
			$item['Blocks'][] = $this->BlockToClient($row, $userId);
		}
		return $item;
	}

	private function BlockToClient(array $row, int $userId): array
	{
		return [
			'Id' => intval($row['Id']),
			'Text' => $row['Text'],
			'AuthorName' => $row['AuthorName'],
			'AuthorEmail' => $row['AuthorEmail'],
			'Created' => $row['Created'],
			'Updated' => $row['Updated'],
			'Mine' => $row['AuthorId'] !== null && intval($row['AuthorId']) === $userId
		];
	}

	public function CreateItem(int $listId, int $userId, $data): array
	{
		Profiling::BeginTimer();
		$list = $this->listService->RequireEditor($listId, $userId);
		$item = AnnotationItemData::FromClient($data, [$list['Type']]);
		$firstBlock = $this->TakeCommentText($item);
		$itemId = $this->items->Insert($listId, $item, $userId);
		if ($item->Type === AnnotationTypes::COMMENT)
			$this->blocks->Insert($itemId, $firstBlock, $userId);
		$this->lists->Touch($listId);
		$created = $this->WithBlocks($this->items->Find($itemId), $userId);
		Profiling::EndTimer();
		return $created;
	}

	// El tipo no se cambia: si hubo un error se elimina el elemento y se crea de nuevo.
	public function UpdateItem(int $itemId, int $userId, $data): array
	{
		Profiling::BeginTimer();
		$current = $this->FindOrFail($itemId);
		$this->listService->RequireEditor(intval($current['ListId']), $userId);
		if (is_array($data) && isset($data['Type']) && $data['Type'] !== $current['Type'])
			throw new PublicException('El tipo de un elemento no se puede cambiar.');
		$item = AnnotationItemData::FromClient($data, [$current['Type']]);
		$this->TakeCommentText($item);
		$this->items->Update($itemId, $item);
		$this->lists->Touch(intval($current['ListId']));
		$updated = $this->WithBlocks($this->items->Find($itemId), $userId);
		Profiling::EndTimer();
		return $updated;
	}

	// El texto de un comentario vive en sus bloques: se separa del elemento, que guarda solo título y forma.
	private function TakeCommentText(AnnotationItemData $item): string
	{
		$text = $item->Description;
		if ($item->Type === AnnotationTypes::COMMENT)
			$item->Description = '';
		return $text;
	}

	// Responder agrega un bloque al comentario: el título y la forma no cambian.
	public function AddBlock(int $itemId, int $userId, $text): array
	{
		Profiling::BeginTimer();
		$item = $this->FindCommentOrFail($itemId);
		$this->listService->RequireEditor(intval($item['ListId']), $userId);
		$this->blocks->Insert($itemId, AnnotationBlockRules::ReadText($text), $userId);
		$this->TouchComment($item);
		$updated = $this->WithBlocks($this->items->Find($itemId), $userId);
		Profiling::EndTimer();
		return $updated;
	}

	public function UpdateBlock(int $blockId, int $userId, $text): array
	{
		Profiling::BeginTimer();
		$block = $this->FindBlockOrFail($blockId);
		$item = $this->FindOrFail(intval($block['ItemId']));
		$this->listService->RequireEditor(intval($item['ListId']), $userId);
		AnnotationBlockRules::CheckCanEdit($this->IsAuthor($block, $userId));
		$this->blocks->UpdateText($blockId, AnnotationBlockRules::ReadText($text));
		$this->TouchComment($item);
		$updated = $this->WithBlocks($this->items->Find(intval($item['Id'])), $userId);
		Profiling::EndTimer();
		return $updated;
	}

	public function DeleteBlock(int $blockId, int $userId): array
	{
		Profiling::BeginTimer();
		$block = $this->FindBlockOrFail($blockId);
		$item = $this->FindOrFail(intval($block['ItemId']));
		$this->listService->RequireEditor(intval($item['ListId']), $userId);
		AnnotationBlockRules::CheckCanRemove($this->blocks->Count(intval($item['Id'])));
		$this->blocks->Delete($blockId);
		$this->TouchComment($item);
		$updated = $this->WithBlocks($this->items->Find(intval($item['Id'])), $userId);
		Profiling::EndTimer();
		return $updated;
	}

	private function IsAuthor(array $block, int $userId): bool
	{
		return $block['AuthorId'] !== null && intval($block['AuthorId']) === $userId;
	}

	private function TouchComment(array $item): void
	{
		$this->items->Touch(intval($item['Id']));
		$this->lists->Touch(intval($item['ListId']));
	}

	private function FindCommentOrFail(int $itemId): array
	{
		$item = $this->FindOrFail($itemId);
		if ($item['Type'] !== AnnotationTypes::COMMENT)
			throw new PublicException('Solo los comentarios admiten respuestas.');
		return $item;
	}

	private function FindBlockOrFail(int $blockId): array
	{
		$block = $this->blocks->Find($blockId);
		if ($block === null)
			throw new PublicException('La respuesta no existe o no tiene acceso a ella.');
		return $block;
	}

	public function DeleteItem(int $itemId, int $userId): void
	{
		Profiling::BeginTimer();
		$current = $this->FindOrFail($itemId);
		$this->listService->RequireEditor(intval($current['ListId']), $userId);
		$this->items->Delete($itemId);
		$this->lists->Touch(intval($current['ListId']));
		Profiling::EndTimer();
	}

	// Con $commit en falso solo lee y valida el archivo. Al confirmar se guardan las filas válidas, todas o ninguna.
	public function Import(int $listId, int $userId, string $format, string $content, bool $commit): array
	{
		Profiling::BeginTimer();
		$list = $this->listService->RequireEditor($listId, $userId);
		$this->CheckHasGeometry($list['Type']);
		$result = AnnotationImporter::Parse($format, $content, $list['Type']);
		$response = $result->ToPreview();
		$response['Imported'] = 0;
		if ($commit)
		{
			if (count($result->Items) == 0)
				throw new PublicException('El archivo no tiene filas válidas para importar.');
			$this->InsertAll($listId, $userId, $result->Items);
			$response['Imported'] = count($result->Items);
		}
		Profiling::EndTimer();
		return $response;
	}

	private function InsertAll(int $listId, int $userId, array $entries): void
	{
		App::Db()->beginTransaction();
		try
		{
			foreach ($entries as $entry)
			{
				$item = $entry['Item'];
				$firstBlock = $this->TakeCommentText($item);
				$itemId = $this->items->Insert($listId, $item, $userId);
				if ($item->Type === AnnotationTypes::COMMENT)
					$this->blocks->Insert($itemId, $firstBlock, $userId);
			}
			$this->lists->Touch($listId);
			App::Db()->commit();
		}
		catch (\Throwable $e)
		{
			App::Db()->rollBack();
			throw $e;
		}
	}

	public function Export(int $listId, int $userId, string $format): array
	{
		Profiling::BeginTimer();
		$this->listService->RoleOrFail($listId, $userId);
		$list = $this->listService->FindOrFail($listId);
		$this->CheckHasGeometry($list['Type']);
		$file = AnnotationExporter::Export($format, $list['Caption'], $this->WithCommentText($this->items->ItemsOfList($listId), $listId));
		Profiling::EndTimer();
		return $file;
	}

	// Para exportar, el texto de un comentario es el de todos sus bloques, uno debajo del otro.
	private function WithCommentText(array $items, int $listId): array
	{
		$texts = [];
		foreach ($this->blocks->BlocksOfList($listId) as $row)
		{
			$texts[intval($row['ItemId'])][] = $row['Text'];
		}
		foreach ($items as $index => $item)
		{
			if ($item['Type'] === AnnotationTypes::COMMENT)
			{
				$items[$index]['Description'] = implode("\n\n", $texts[intval($item['Id'])] ?? []);
			}
		}
		return $items;
	}

	// Las vistas guardan una dirección, no una forma: no se importan ni se exportan como GeoJSON, KML o CSV de puntos.
	private function CheckHasGeometry(string $listType): void
	{
		if (AnnotationTypes::HasGeometry($listType) == false)
			throw new PublicException('Las listas de vistas no se importan ni se descargan.');
	}

	private function FindOrFail(int $itemId): array
	{
		$item = $this->items->Find($itemId);
		if ($item === null)
			throw new PublicException('El elemento no existe o no tiene acceso a él.');
		return $item;
	}
}
