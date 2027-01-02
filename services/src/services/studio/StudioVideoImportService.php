<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\db\content\VideoModel;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Importación de videos desde los zip de producción. El navegador lee el zip y envía los datos ya interpretados. */
class StudioVideoImportService extends BaseService
{
	// Nombres con los que se cargaron los archivos antes de que existieran las claves.
	private const SOURCE_SUFFIXES = ['_gem.mp4', '.mp4'];

	/** De las cartografías y delimitaciones pedidas, las que se pueden vincular: existen y no son privadas. */
	public function GetLinkableSources(array $workIds, array $boundaryIds) : array
	{
		Profiling::BeginTimer();
		$works = [];
		foreach ($workIds as $workId)
		{
			$work = App::Db()->fetchAssoc("SELECT wrk_id AS WorkId, met_title AS Caption FROM work
				JOIN metadata ON met_id = wrk_metadata_id WHERE wrk_id = ? AND wrk_is_private = 0", [intval($workId)]);
			if ($work !== null)
				$works[] = $work;
		}
		$boundaries = [];
		foreach ($boundaryIds as $boundaryId)
		{
			$boundary = App::Db()->fetchAssoc("SELECT bou_id AS BoundaryId, bou_caption AS Caption FROM boundary
				WHERE bou_id = ? AND bou_is_private = 0", [intval($boundaryId)]);
			if ($boundary !== null)
				$boundaries[] = $boundary;
		}
		Profiling::EndTimer();
		return array_merge($works, $boundaries);
	}

	/**
	 * Crea o actualiza un video con sus archivos ya subidos.
	 * @param array $data los campos del video, más Key, LongVideoKey, ShortVideoKeys y Subtitles.
	 * @param array|null $metadata medidas, duración, nombre de origen y huella del archivo. Nulo: el archivo no cambió.
	 */
	public function ImportVideo(array $data, ?string $bucketId, ?string $coverDataUrl, ?array $metadata, bool $publish) : array
	{
		Profiling::BeginTimer();
		$key = trim((string) ($data['Key'] ?? ''));
		if ($key === '')
			throw new PublicException('Al video le falta la clave que lo identifica.');
		$this->CheckKeyIsFree($key, intval($data['Id'] ?? 0));

		$videos = new StudioVideoService();
		$isNew = empty($data['Id']);
		if ($isNew)
			$data['Status'] = 'D';
		$videoId = $videos->UpdateVideo($data)['Id'];
		$videos->StoreUploadedFiles($videoId, $bucketId, $coverDataUrl, $metadata);

		$this->LinkWithLongVideo($videoId, (string) ($data['LongVideoKey'] ?? ''));
		$this->LinkShortVideos($videoId, $key, $data['ShortVideoKeys'] ?? []);
		(new VideoFileNames())->Apply($videoId);
		if ($isNew && $publish)
			(new VideoModel())->Update($videoId, ['cvi_status' => 'P']);

		ContentHistory::MarkContentChanged();
		$result = $videos->GetVideo($videoId);
		Profiling::EndTimer();
		return $result;
	}

	private function CheckKeyIsFree(string $key, int $videoId) : void
	{
		$owner = App::Db()->fetchAssoc("SELECT cvi_caption FROM content_video WHERE cvi_key = ? AND cvi_id <> ?", [$key, $videoId]);
		if ($owner !== null)
			throw new PublicException('La clave «' . $key . '» ya corresponde al video «' . $owner['cvi_caption'] . '».');
	}

	/** Si el video largo todavía no está, guarda su clave: LinkShortVideos completa el vínculo cuando se importe. */
	private function LinkWithLongVideo(int $videoId, string $longKey) : void
	{
		if ($longKey === '')
			return;
		$longVideoId = $this->FindByKeyOrSource($longKey, false);
		$pendingKey = null;
		if ($longVideoId === null)
			$pendingKey = $longKey;
		$values = ['cvi_long_video_key' => $pendingKey];
		if ($longVideoId !== null)
			$values['cvi_long_video_id'] = $longVideoId;
		(new VideoModel())->Update($videoId, $values);
	}

	/** Los cortos que ya tienen otro video largo lo conservan: ese vínculo se eligió en studio. */
	private function LinkShortVideos(int $longVideoId, string $longKey, array $shortKeys) : void
	{
		$model = new VideoModel();
		if (intval($model->Find($longVideoId)['IsVertical']) === 1)
			return;
		$rows = App::Db()->fetchAll("SELECT cvi_id FROM content_video WHERE cvi_long_video_key = ? AND cvi_is_vertical = 1", [$longKey]);
		$shortIds = array_map('intval', array_column($rows, 'cvi_id'));
		foreach ($shortKeys as $shortKey)
		{
			$shortId = $this->FindByKeyOrSource((string) $shortKey, true);
			if ($shortId !== null)
				$shortIds[] = $shortId;
		}
		$history = new ContentHistory();
		foreach (array_unique($shortIds) as $shortId)
		{
			if ($model->Find($shortId)['LongVideoId'] === null)
			{
				$history->Record('content_video', $shortId);
				$model->Update($shortId, ['cvi_long_video_id' => $longVideoId, 'cvi_long_video_key' => null]);
			}
		}
	}

	private function FindByKeyOrSource(string $key, bool $isVertical) : ?int
	{
		Profiling::BeginTimer();
		$sources = array_map(fn($suffix) => $key . $suffix, self::SOURCE_SUFFIXES);
		$row = App::Db()->fetchAssoc("SELECT cvi_id FROM content_video
			WHERE (cvi_key = ? OR (cvi_key IS NULL AND cvi_source IN (?, ?))) AND cvi_is_vertical = ?
			ORDER BY cvi_key IS NULL, cvi_id LIMIT 1", [$key, $sources[0], $sources[1], intval($isVertical)]);
		$result = null;
		if ($row !== null)
			$result = intval($row['cvi_id']);
		Profiling::EndTimer();
		return $result;
	}
}
