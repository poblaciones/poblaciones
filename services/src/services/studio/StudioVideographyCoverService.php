<?php

namespace helena\services\studio;

use helena\db\content\VideographyScriptModel;
use helena\services\common\BaseService;
use helena\services\content\videographies\CoverImages;
use minga\framework\Profiling;
use minga\framework\PublicException;

/** Las carátulas se dibujan en el navegador de quien administra, que las pide y las devuelve por tramos. */
class StudioVideographyCoverService extends BaseService
{
	private const COVERS_PER_STEP = 10;
	private const ROWS_PER_LISTING_STEP = 50;

	private VideographyScriptModel $model;
	private CoverImages $images;

	public function __construct(?VideographyScriptModel $model = null, ?CoverImages $images = null)
	{
		if ($model === null)
			$model = new VideographyScriptModel();
		if ($images === null)
			$images = new CoverImages();
		$this->model = $model;
		$this->images = $images;
	}

	/** Un tramo de las videografías al día, con los datos para dibujar las carátulas que les faltan. */
	public function GetPending(int $afterId) : array
	{
		Profiling::BeginTimer();
		if (!$this->images->CanStore())
			throw new PublicException('La caché está deshabilitada en este servidor: no se pueden guardar carátulas.');
		$rows = $this->model->CurrentCovers($afterId, self::COVERS_PER_STEP);
		$pending = [];
		foreach ($rows as $row)
		{
			$afterId = intval($row['vsc_id']);
			if (!$this->images->Has($row['vsc_hash']))
				$pending[] = ['Id' => $afterId, 'Hash' => $row['vsc_hash'],
					'Cover' => json_decode($row['vsc_cover'], true, 512, JSON_THROW_ON_ERROR)];
		}
		$result = ['Covers' => $pending, 'AfterId' => $afterId, 'Processed' => count($rows),
			'Done' => count($rows) < self::COVERS_PER_STEP, 'Total' => $this->model->CountCurrentCovers()];
		Profiling::EndTimer();
		return $result;
	}

	/** Un tramo de las videografías al día que ya tienen carátula, con su lugar, para poder revisarlas. */
	public function GetStored(int $afterId) : array
	{
		Profiling::BeginTimer();
		$rows = $this->model->CurrentCovers($afterId, self::ROWS_PER_LISTING_STEP);
		$stored = [];
		foreach ($rows as $row)
		{
			$afterId = intval($row['vsc_id']);
			$image = $this->images->Find($row['vsc_hash']);
			if ($image !== null)
			{
				$cover = json_decode($row['vsc_cover'], true, 512, JSON_THROW_ON_ERROR);
				$stored[] = ['Id' => $afterId, 'PlaceId' => intval($row['ItemId']), 'Place' => $cover['lugar']['nombre'],
					'Context' => $cover['lugar']['contexto'], 'Title' => $cover['volanta'],
					'Image' => 'data:image/jpeg;base64,' . base64_encode($image)];
			}
		}
		$result = ['Covers' => $stored, 'AfterId' => $afterId, 'Done' => count($rows) < self::ROWS_PER_LISTING_STEP];
		Profiling::EndTimer();
		return $result;
	}

	/** No guarda la imagen de una videografía que cambió mientras se la dibujaba. */
	public function Store(int $id, string $hash, string $image) : array
	{
		Profiling::BeginTimer();
		$isCurrent = $this->model->HashOf($id) === $hash;
		if ($isCurrent)
			$this->images->Store($hash, $image);
		Profiling::EndTimer();
		return ['Stored' => $isCurrent];
	}

	public function Clear() : array
	{
		Profiling::BeginTimer();
		$this->images->Clear();
		Profiling::EndTimer();
		return ['Status' => 'OK'];
	}
}
