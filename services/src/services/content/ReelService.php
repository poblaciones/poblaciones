<?php

namespace helena\services\content;

use helena\db\content\LikeModel;
use helena\db\content\PublicWorkModel;
use helena\db\content\VideoModel;
use helena\services\common\BaseService;
use helena\services\content\videographies\VideographyStore;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Lo que el visor vertical muestra sobre cada pieza: quién la firma y cuántos «me gusta» tiene. */
class ReelService extends BaseService
{
	public const KIND_VIDEO = 'video';
	public const KIND_VIDEOGRAPHY = 'videography';
	public const MAXIMUM_LIKES_PER_HOUR = 120;
	private const VISITOR_PATTERN = '/^[a-zA-Z0-9-]{16,64}$/D';

	/** $topic solo corresponde a las videografías, cuyo $id es el del lugar. Su firma es el lugar, que el sitio ya conoce. */
	public function GetInfo(string $kind, int $id, ?string $topic) : array
	{
		Profiling::BeginTimer();
		self::CheckPiece($kind, $topic);
		$author = null;
		if ($kind === self::KIND_VIDEO)
			$author = $this->AuthorOfVideo($id);
		$result = ['Likes' => $this->CountLikes($kind, $id, $topic), 'Author' => $author];
		Profiling::EndTimer();
		return $result;
	}

	public function SetLike(string $kind, int $id, ?string $topic, string $visitor, bool $isLiked) : array
	{
		Profiling::BeginTimer();
		self::CheckPiece($kind, $topic);
		$this->CheckExists($kind, $id, $topic);
		$visitorHash = self::HashOfVisitor($visitor);
		HourlyLimit::Check('likes', self::MAXIMUM_LIKES_PER_HOUR, 'Se superó la cantidad de valoraciones permitida por hora.');
		$model = new LikeModel();
		if ($kind === self::KIND_VIDEO)
		{
			if ($isLiked)
				$model->AddToVideo($id, $visitorHash);
			else
				$model->RemoveFromVideo($id, $visitorHash);
		}
		else
		{
			if ($isLiked)
				$model->AddToVideography($id, $topic, $visitorHash);
			else
				$model->RemoveFromVideography($id, $topic, $visitorHash);
		}
		$result = ['Likes' => $this->CountLikes($kind, $id, $topic)];
		Profiling::EndTimer();
		return $result;
	}

	public static function CheckPiece(string $kind, ?string $topic) : void
	{
		if ($kind !== self::KIND_VIDEO && $kind !== self::KIND_VIDEOGRAPHY)
			throw new PublicException('El tipo de contenido no es válido.');
		if ($kind === self::KIND_VIDEOGRAPHY && preg_match('/^\w{1,40}$/D', (string) $topic) !== 1)
			throw new PublicException('El tema de la videografía no es válido.');
	}

	public static function HashOfVisitor(string $visitor) : string
	{
		if (preg_match(self::VISITOR_PATTERN, $visitor) !== 1)
			throw new PublicException('El identificador del navegador no es válido.');
		return sha1($visitor);
	}

	/** La institución de su primera cartografía pública o, si no la tiene, su primer autor. */
	public static function ChooseAuthor(array $institutions, ?string $authors) : ?array
	{
		if (count($institutions) > 0)
		{
			$institution = $institutions[0];
			return ['Type' => AuthorService::TYPE_INSTITUTION, 'Caption' => $institution['Caption'],
				'Slug' => Slug::FromCaption($institution['Caption']), 'WorkId' => intval($institution['WorkId']),
				'ImageId' => $institution['ImageId']];
		}
		$names = AuthorNames::Links($authors);
		if (count($names) === 0)
			return null;
		return ['Type' => AuthorService::TYPE_AUTHOR, 'Caption' => $names[0]['Caption'], 'Slug' => $names[0]['Slug'],
			'WorkId' => null, 'ImageId' => null];
	}

	private function AuthorOfVideo(int $videoId) : ?array
	{
		$model = new PublicWorkModel();
		foreach ((new VideoModel())->Sources($videoId) as $source)
		{
			if ($source['WorkId'] !== null)
			{
				$works = $model->ByIds([$source['WorkId']]);
				if (count($works) > 0)
				{
					$author = self::ChooseAuthor($model->InstitutionsOfWorks([$source['WorkId']]), $works[0]['Authors']);
					if ($author !== null)
						return $author;
				}
			}
		}
		return null;
	}

	private function CountLikes(string $kind, int $id, ?string $topic) : int
	{
		if ($kind === self::KIND_VIDEO)
			return (new LikeModel())->CountOfVideo($id);
		return (new LikeModel())->CountOfVideography($id, $topic);
	}

	private function CheckExists(string $kind, int $id, ?string $topic) : void
	{
		if ($kind === self::KIND_VIDEO)
		{
			$video = (new VideoModel())->Find($id);
			$exists = $video !== null && $video['Status'] === 'P';
		}
		else
			$exists = in_array($topic, (new VideographyStore())->TopicsFor($id), true);
		if (!$exists)
			throw new PublicException('El contenido no está disponible.');
	}
}
