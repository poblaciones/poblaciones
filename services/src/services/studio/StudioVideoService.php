<?php

namespace helena\services\studio;

use helena\classes\Account;
use helena\classes\App;
use helena\db\content\VideoModel;
use helena\entities\content as entities;
use helena\services\backoffice\ImportService;
use helena\services\common\BaseService;
use helena\services\content\MediaStorage;
use helena\services\content\PlainText;
use helena\services\content\Slug;
use minga\framework\FileBucket;
use minga\framework\Profiling;
use minga\framework\PublicException;

class StudioVideoService extends BaseService
{
	private const COVER_MAX_WIDTH = 1920;
	private const VIDEO_EXTENSION = 'mp4';
	private const WARNING_FRACTION = 0.8;

	public function GetVideos() : array
	{
		return (new VideoModel())->All();
	}

	public function GetVideo(int $videoId) : array
	{
		$model = new VideoModel();
		$video = $model->Find($videoId);
		if ($video === null)
			throw new PublicException('El video ya no existe.');
		$video = array_merge($video, $model->ProductionData($videoId));
		$video['TopicIds'] = $model->TopicIds($videoId);
		$video['Sources'] = $model->Sources($videoId);
		$video['Chapters'] = $model->Chapters($videoId);
		$video['MediaUrl'] = App::Settings()->Content()->MediaUrl;
		return $video;
	}

	/** @param array $data los campos del video tal como los envía studio. */
	public function UpdateVideo(array $data) : array
	{
		Profiling::BeginTimer();
		$model = new VideoModel();
		$videoId = intval($data['Id'] ?? 0);
		$previous = null;
		if ($videoId > 0)
			$previous = $this->GetVideo($videoId);

		$values = $this->ValuesFrom($data, $videoId);
		$this->CheckCanBeSaved($values, $previous);

		$history = new ContentHistory();
		if ($videoId > 0)
		{
			$history->Record('content_video', $videoId);
			$model->Update($videoId, $values);
			$this->RedirectPreviousAddress($previous, $values);
		}
		else
		{
			$videoId = $model->Insert($values);
			$history->RecordCreation('content_video', $videoId);
		}
		$model->ReplaceTopics($videoId, array_map('intval', $data['TopicIds']));
		$model->ReplaceSources($videoId, $this->SourcesFrom($data['Sources']));
		$model->ReplaceChapters($videoId, $this->ChaptersFrom($data['Chapters']));
		(new VideoFileNames())->Apply($videoId);

		ContentHistory::MarkContentChanged();
		Profiling::EndTimer();
		return ['Id' => $videoId, 'Slug' => $values['cvi_slug']];
	}

	public function PublishVideos(array $videoIds) : array
	{
		$model = new VideoModel();
		$history = new ContentHistory();
		$skipped = [];
		foreach ($videoIds as $videoId)
		{
			$video = $this->GetVideo(intval($videoId));
			if ($video['File'] === null || $video['Cover'] === null)
				$skipped[] = $video['Caption'];
			else
			{
				$history->Record('content_video', intval($videoId));
				$model->Update(intval($videoId), ['cvi_status' => 'P']);
			}
		}
		ContentHistory::MarkContentChanged();
		return ['Skipped' => $skipped];
	}

	public function DeleteVideo(int $videoId) : string
	{
		$video = $this->GetVideo($videoId);
		(new ContentHistory())->Record('content_video', $videoId);
		(new VideoModel())->Delete($videoId);
		$storage = MediaStorage::FromProjectStorage();
		$storage->Delete($video['File']);
		$storage->Delete($video['Cover']);
		ContentHistory::MarkContentChanged();
		return self::OK;
	}

	public function StartUpload() : array
	{
		return ['BucketId' => FileBucket::Create()->id];
	}

	public function UploadChunk(string $bucketId, int $offset) : array
	{
		return (new ImportService())->FileChunkImport($bucketId, $offset);
	}

	/** Asigna al video el archivo y la carátula subidos. Cualquiera de los dos puede faltar. */
	public function CompleteUpload(int $videoId, ?string $videoBucketId, ?string $coverDataUrl, array $metadata) : array
	{
		$video = $this->GetVideo($videoId);
		if ($videoBucketId === null && $coverDataUrl === null)
			return $video;
		(new ContentHistory())->Record('content_video', $videoId);

		$this->StoreUploadedFiles($videoId, $videoBucketId, $coverDataUrl, $metadata);
		(new VideoFileNames())->Apply($videoId);

		ContentHistory::MarkContentChanged();
		return $this->GetVideo($videoId);
	}

	/** Parte de CompleteUpload y de la importación: quien la llama registra la historia y renombra los archivos. */
	public function StoreUploadedFiles(int $videoId, ?string $videoBucketId, ?string $coverDataUrl, ?array $metadata) : void
	{
		if ($videoBucketId !== null)
			$this->AssignVideoFile($this->GetVideo($videoId), $videoBucketId, $metadata);
		if ($coverDataUrl !== null)
			$this->AssignCover($this->GetVideo($videoId), $coverDataUrl);
	}

	public function GetStorageUsage() : array
	{
		$used = MediaStorage::FromProjectStorage()->UsedBytes();
		$maximum = App::Settings()->Content()->MaxStorageGB * 1024 * 1024 * 1024;
		return ['UsedBytes' => $used, 'MaximumBytes' => $maximum, 'IsAlmostFull' => $used >= $maximum * self::WARNING_FRACTION];
	}

	public function GetTopics() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT lgr_id AS Id, lgr_caption AS Caption, lgr_slug AS Slug FROM metric_group ORDER BY lgr_order, lgr_caption");
		Profiling::EndTimer();
		return $result;
	}

	/** Cartografías públicas publicadas y delimitaciones cuyo nombre contiene el texto. */
	public function SearchSources(string $text) : array
	{
		Profiling::BeginTimer();
		$pattern = '%' . str_replace(['%', '_'], ['\\%', '\\_'], trim($text)) . '%';
		$works = App::Db()->fetchAll("SELECT wrk_id AS WorkId, met_title AS Caption FROM work JOIN metadata ON met_id = wrk_metadata_id
			WHERE wrk_is_private = 0 AND met_title LIKE ? ORDER BY met_title LIMIT 20", [$pattern]);
		$boundaries = App::Db()->fetchAll("SELECT bou_id AS BoundaryId, bou_caption AS Caption FROM boundary
			WHERE bou_is_private = 0 AND bou_caption LIKE ? ORDER BY bou_caption LIMIT 20", [$pattern]);
		$result = array_merge($works, $boundaries);
		Profiling::EndTimer();
		return $result;
	}

	public function GetVideoTypes() : array
	{
		return App::Orm()->findAll(entities\ContentVideoType::class, ['Order' => 'ASC']);
	}

	public function UpdateVideoType(entities\ContentVideoType $type) : string
	{
		Profiling::BeginTimer();
		if (trim((string) $type->getCaption()) === '' || trim((string) $type->getCaptionPlural()) === '')
			throw new PublicException('El tipo necesita nombre en singular y en plural.');
		if (!in_array($type->getProfile(), ['720p', '1080p'], true))
			throw new PublicException('El perfil debe ser 720p o 1080p.');
		$prefix = str_replace('-', '_', Slug::FromCaption((string) $type->getFilePrefix(), 30));
		if ($prefix === '')
			$prefix = str_replace('-', '_', Slug::FromCaption($type->getCaption(), 30));
		$type->setFilePrefix($prefix);
		if (!$type->getSlug())
			$type->setSlug(Slug::FromCaption($type->getCaptionPlural(), 60));
		if ($type->getOrder() === null)
			$type->setOrder(App::Db()->fetchScalarInt("SELECT IFNULL(MAX(cvt_order) + 1, 0) FROM content_video_type"));

		$history = new ContentHistory();
		$isNew = !$type->getId();
		if (!$isNew)
			$history->Record('content_video_type', $type->getId());
		App::Orm()->save($type);
		if ($isNew)
			$history->RecordCreation('content_video_type', $type->getId());
		else
			$this->RenameFilesOfType($type->getId());
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function DeleteVideoType(int $typeId) : string
	{
		Profiling::BeginTimer();
		$uses = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_video WHERE cvi_video_type_id = ?", [$typeId]);
		if ($uses > 0)
			throw new PublicException('No se puede eliminar el tipo: lo usan ' . $uses . ' videos.');
		$type = App::Orm()->find(entities\ContentVideoType::class, $typeId);
		(new ContentHistory())->Record('content_video_type', $typeId);
		App::Orm()->delete($type);
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	private function RenameFilesOfType(int $typeId) : void
	{
		$names = new VideoFileNames();
		foreach ((new VideoModel())->IdsOfType($typeId) as $videoId)
			$names->Apply($videoId);
	}

	private function ValuesFrom(array $data, int $videoId) : array
	{
		$caption = PlainText::Clean((string) ($data['Caption'] ?? ''));
		if ($caption === '')
			throw new PublicException('Falta el título.');
		if (empty($data['TypeId']))
			throw new PublicException('Falta el tipo.');
		if (\DateTime::createFromFormat('Y-m-d', (string) ($data['Date'] ?? '')) === false)
			throw new PublicException('La fecha no es válida.');
		$status = $data['Status'] ?? 'D';
		if ($status !== 'D' && $status !== 'P')
			throw new PublicException('El estado no es válido.');

		$values = [
			'cvi_video_type_id' => intval($data['TypeId']),
			'cvi_long_video_id' => $this->NullableId($data['LongVideoId'] ?? null, $videoId),
			'cvi_caption' => $caption,
			'cvi_slug' => $this->ResolveSlug((string) ($data['Slug'] ?? ''), $caption, $videoId),
			'cvi_summary' => PlainText::Clean((string) ($data['Summary'] ?? '')),
			'cvi_description' => PlainText::Clean((string) ($data['Description'] ?? '')),
			'cvi_credits' => PlainText::Clean((string) ($data['Credits'] ?? '')),
			'cvi_status' => $status,
			'cvi_date' => $data['Date'],
			'cvi_youtube_id' => $this->YoutubeId((string) ($data['YoutubeId'] ?? '')),
			'cvi_user_id' => Account::Current()->GetUserId(),
		];
		return array_merge($values, $this->ProductionValuesFrom($data));
	}

	/** Solo se modifican los que vienen: la edición común no envía la clave ni los subtítulos. */
	private function ProductionValuesFrom(array $data) : array
	{
		$values = [];
		if (!empty($data['Key']))
			$values['cvi_key'] = $data['Key'];
		// json_encode escapa los emojis, que la conexión a la base (utf8 de tres bytes) no admite.
		if (isset($data['Social']))
			$values['cvi_social'] = json_encode($data['Social'], JSON_THROW_ON_ERROR);
		if (isset($data['Subtitles']))
			$values['cvi_subtitles'] = json_encode($data['Subtitles'], JSON_THROW_ON_ERROR);
		return $values;
	}

	private function NullableId($value, int $ownId) : ?int
	{
		if (empty($value) || intval($value) === $ownId)
			return null;
		return intval($value);
	}

	/** Acepta el identificador o la dirección completa del video. */
	public static function YoutubeId(string $text) : ?string
	{
		$text = trim($text);
		if ($text === '')
			return null;
		if (preg_match('#(?:youtu\.be/|v=|shorts/|embed/)([A-Za-z0-9_-]{11})#', $text, $matches) === 1)
			return $matches[1];
		if (preg_match('#^[A-Za-z0-9_-]{11}$#D', $text) === 1)
			return $text;
		throw new PublicException('No se reconoce el identificador de YouTube.');
	}

	private function ResolveSlug(string $requested, string $caption, int $videoId) : string
	{
		$model = new VideoModel();
		$slug = Slug::FromCaption($requested);
		if ($slug !== '')
		{
			if ($model->SlugExists($slug, $videoId))
				throw new PublicException('Ya hay otro video con la dirección «' . $slug . '».');
			return $slug;
		}
		$base = Slug::FromCaption($caption);
		$slug = $base;
		$number = 2;
		while ($model->SlugExists($slug, $videoId))
		{
			$slug = $base . '-' . $number;
			$number++;
		}
		return $slug;
	}

	private function CheckCanBeSaved(array $values, ?array $previous) : void
	{
		if ($values['cvi_status'] !== 'P')
			return;
		if ($previous === null || $previous['File'] === null || $previous['Cover'] === null)
			throw new PublicException('Para publicar un video hacen falta el archivo y la carátula.');
	}

	private function SourcesFrom(array $sources) : array
	{
		$result = [];
		foreach ($sources as $source)
		{
			$workId = null;
			$boundaryId = null;
			if (!empty($source['WorkId']))
				$workId = intval($source['WorkId']);
			else if (!empty($source['BoundaryId']))
				$boundaryId = intval($source['BoundaryId']);
			if ($workId !== null || $boundaryId !== null)
				$result[] = ['WorkId' => $workId, 'BoundaryId' => $boundaryId];
		}
		return $result;
	}

	private function ChaptersFrom(array $chapters) : array
	{
		$result = [];
		foreach ($chapters as $chapter)
		{
			$caption = PlainText::Clean((string) $chapter['Caption']);
			if ($caption !== '')
				$result[] = ['Second' => max(0, intval($chapter['Second'])), 'Caption' => $caption];
		}
		return $result;
	}

	private function RedirectPreviousAddress(array $previous, array $values) : void
	{
		if ($previous['Status'] === 'P' && $previous['Slug'] !== $values['cvi_slug'])
			(new RedirectRegistry())->Set('content/video/' . $previous['Slug'], '/content/video/' . $values['cvi_slug']);
	}

	private function AssignVideoFile(array $video, string $bucketId, array $metadata) : void
	{
		$uploaded = FileBucket::Load($bucketId)->path . '/file.dat';
		if (!is_file($uploaded))
			throw new PublicException('El archivo no terminó de subir.');
		$this->CheckIsMp4($uploaded);
		if (isset($metadata['Sha256']) && hash_file('sha256', $uploaded) !== $metadata['Sha256'])
			throw new PublicException('El archivo de video recibido no coincide con el que declara el zip.');
		$bytes = filesize($uploaded);
		$usage = $this->GetStorageUsage();
		if ($usage['UsedBytes'] + $bytes > $usage['MaximumBytes'])
			throw new PublicException('No hay espacio: la carpeta de medios llegaría a superar el tope configurado.');

		$storage = MediaStorage::FromProjectStorage();
		$storage->Delete($video['File']);
		$video['IsVertical'] = intval(intval($metadata['Height']) > intval($metadata['Width']));
		$file = (new VideoFileNames())->PathFor($video) . '.' . self::VIDEO_EXTENSION;
		$version = MediaStorage::Version($uploaded);
		$storage->Place($uploaded, $file);
		(new VideoModel())->Update(intval($video['Id']), [
			'cvi_file' => $file,
			'cvi_file_version' => $version,
			'cvi_file_bytes' => $bytes,
			'cvi_width' => intval($metadata['Width']),
			'cvi_height' => intval($metadata['Height']),
			'cvi_duration_seconds' => intval(round(floatval($metadata['DurationSeconds']))),
			'cvi_is_vertical' => $video['IsVertical'],
			'cvi_source' => mb_substr((string) $metadata['SourceName'], 0, 255),
		]);
	}

	private function AssignCover(array $video, string $coverDataUrl) : void
	{
		// Primero se guarda con un nombre provisorio; VideoFileNames lo deja junto al video.
		$storage = MediaStorage::FromProjectStorage();
		$uploaded = ImageStorage::StoreDataUrl($coverDataUrl, VideoFileNames::FolderFor($video), 'caratula', self::COVER_MAX_WIDTH);
		$storage->Delete($video['Cover']);
		(new VideoModel())->Update(intval($video['Id']), [
			'cvi_cover' => $uploaded,
			'cvi_cover_version' => MediaStorage::Version($storage->FullPath($uploaded)),
		]);
	}

	private function CheckIsMp4(string $path) : void
	{
		$header = file_get_contents($path, false, null, 0, 12);
		if (substr($header, 4, 4) !== 'ftyp')
			throw new PublicException('El archivo no es un MP4.');
	}
}
