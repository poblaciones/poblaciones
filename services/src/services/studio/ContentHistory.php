<?php

namespace helena\services\studio;

use helena\classes\Account;
use helena\classes\App;
use helena\classes\VersionUpdater;
use helena\db\content\VideoModel;
use minga\framework\PublicException;

/** Historia de cambios. Toda escritura de contenidos pasa por acá. */
class ContentHistory
{
	// Nombre de tabla => clave primaria. Solo estas tablas pueden leerse y restaurarse.
	private const TABLES = [
		'content_page' => 'cpa_id',
		'content_link' => 'clk_id',
		'content_redirect' => 'crd_id',
		'content_video' => 'cvi_id',
		'content_video_type' => 'cvt_id',
	];
	private const KEPT_ENTRIES = 50;
	private const CHILDREN = '_children';

	/** Debe llamarse antes de modificar o eliminar la fila. */
	public function Record(string $table, int $rowId) : void
	{
		$this->Insert($table, $rowId, json_encode($this->Snapshot($table, $rowId), JSON_UNESCAPED_UNICODE));
	}

	public function RecordCreation(string $table, int $rowId) : void
	{
		$this->Insert($table, $rowId, null);
	}

	/** Marca que cambiaron contenidos publicados, para que los navegadores renueven su copia. */
	public static function MarkContentChanged() : void
	{
		VersionUpdater::Increment('CONTENT_EDIT');
	}

	public function GetEntries(string $table, int $rowId) : array
	{
		$this->PrimaryKey($table);
		return App::Db()->fetchAll("SELECT chi_id AS Id, chi_date AS Date, chi_previous AS Previous,
				CONCAT(usr_firstname, ' ', usr_lastname) AS UserName
			FROM content_history LEFT JOIN user ON usr_id = chi_user_id
			WHERE chi_table = ? AND chi_row_id = ? AND chi_previous IS NOT NULL
			ORDER BY chi_id DESC", [$table, $rowId]);
	}

	public function Restore(int $entryId) : void
	{
		$entry = App::Db()->fetchAssoc("SELECT chi_table, chi_row_id, chi_previous FROM content_history WHERE chi_id = ?", [$entryId]);
		if ($entry === null || $entry['chi_previous'] === null)
			throw new PublicException('No se encontró el cambio a restaurar.');

		$table = $entry['chi_table'];
		$rowId = intval($entry['chi_row_id']);
		$primaryKey = $this->PrimaryKey($table);
		$row = json_decode($entry['chi_previous'], true);
		$children = null;
		if (array_key_exists(self::CHILDREN, $row))
		{
			$children = $row[self::CHILDREN];
			unset($row[self::CHILDREN]);
		}

		$this->Record($table, $rowId);
		unset($row[$primaryKey]);
		// Los archivos no se versionan: se conservan los actuales, con el nombre que corresponda.
		if ($table === 'content_video')
			unset($row['cvi_file'], $row['cvi_file_version'], $row['cvi_file_bytes'], $row['cvi_cover'], $row['cvi_cover_version']);
		$assignments = [];
		foreach (array_keys($row) as $column)
			$assignments[] = "`$column` = ?";
		$params = array_values($row);
		$params[] = $rowId;
		App::Db()->exec("UPDATE $table SET " . implode(', ', $assignments) . " WHERE $primaryKey = ?", $params);

		if ($children !== null)
		{
			$this->RestoreVideoChildren($rowId, $children);
			(new VideoFileNames())->Apply($rowId);
		}
		self::MarkContentChanged();
	}

	private function RestoreVideoChildren(int $videoId, array $children) : void
	{
		$model = new VideoModel();
		$model->ReplaceTopics($videoId, $children['TopicIds']);
		$model->ReplaceSources($videoId, $children['Sources']);
		$model->ReplaceChapters($videoId, $children['Chapters']);
	}

	private function Snapshot(string $table, int $rowId) : array
	{
		$primaryKey = $this->PrimaryKey($table);
		$row = App::Db()->fetchAssoc("SELECT * FROM $table WHERE $primaryKey = ?", [$rowId]);
		if ($row === null)
			throw new PublicException('El elemento ya no existe.');

		if ($table === 'content_video')
		{
			$model = new VideoModel();
			$row[self::CHILDREN] = [
				'TopicIds' => $model->TopicIds($rowId),
				'Sources' => $model->Sources($rowId),
				'Chapters' => $model->Chapters($rowId),
			];
		}
		return $row;
	}

	private function Insert(string $table, int $rowId, ?string $previous) : void
	{
		$this->PrimaryKey($table);
		App::Db()->exec("INSERT INTO content_history (chi_table, chi_row_id, chi_user_id, chi_date, chi_previous)
			VALUES (?, ?, ?, NOW(), ?)", [$table, $rowId, Account::Current()->GetUserId(), $previous]);
		$this->DiscardOldEntries($table, $rowId);
	}

	private function DiscardOldEntries(string $table, int $rowId) : void
	{
		$oldestKept = App::Db()->fetchAssoc("SELECT chi_id FROM content_history WHERE chi_table = ? AND chi_row_id = ?
			ORDER BY chi_id DESC LIMIT " . (self::KEPT_ENTRIES - 1) . ", 1", [$table, $rowId]);
		if ($oldestKept !== null)
			App::Db()->exec("DELETE FROM content_history WHERE chi_table = ? AND chi_row_id = ? AND chi_id < ?",
				[$table, $rowId, $oldestKept['chi_id']]);
	}

	private function PrimaryKey(string $table) : string
	{
		if (!array_key_exists($table, self::TABLES))
			throw new PublicException('No hay historia de cambios para ese contenido.');
		return self::TABLES[$table];
	}
}
