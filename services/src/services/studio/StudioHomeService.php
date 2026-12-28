<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\services\common\BaseService;
use minga\framework\Profiling;

class StudioHomeService extends BaseService
{
	public function GetSummary() : array
	{
		Profiling::BeginTimer();
		$ret = [
			'Storage' => (new StudioVideoService())->GetStorageUsage(),
			'Pending' => $this->GetPending(),
		];
		Profiling::EndTimer();
		return $ret;
	}

	/** Cada grupo pendiente con los elementos que lo componen. Los grupos vacíos no se informan. */
	private function GetPending() : array
	{
		Profiling::BeginTimer();
		$groups = [
			'videoDrafts' => ['Videos en borrador', "SELECT cvi_id AS Id, cvi_caption AS Caption FROM content_video WHERE cvi_status = 'D'"],
			'newsDrafts' => ['Novedades en borrador', "SELECT cpa_id AS Id, cpa_caption AS Caption FROM content_page WHERE cpa_status = 'D' AND cpa_type = 'N'"],
			'pageDrafts' => ['Páginas en borrador', "SELECT cpa_id AS Id, cpa_caption AS Caption FROM content_page WHERE cpa_status = 'D' AND cpa_type = 'T'"],
			'videoWithoutSource' => ['Videos sin cartografía ni delimitación', "SELECT cvi_id AS Id, cvi_caption AS Caption FROM content_video
				JOIN content_video_type ON cvt_id = cvi_video_type_id
				WHERE cvt_slug = 'cartografias' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id)"],
			'videoWithoutCover' => ['Videos sin archivo o sin carátula', "SELECT cvi_id AS Id, cvi_caption AS Caption FROM content_video
				WHERE cvi_file IS NULL OR cvi_cover IS NULL"],
			'videoWithoutYoutube' => ['Videos sin YouTube', "SELECT cvi_id AS Id, cvi_caption AS Caption FROM content_video
				WHERE cvi_youtube_id IS NULL AND cvi_status = 'P'"],
			// work guarda las cartografías publicadas.
			'videoWithMissingSource' => ['Videos con una cartografía o delimitación que ya no está', "SELECT DISTINCT cvi_id AS Id, cvi_caption AS Caption
				FROM content_video_source JOIN content_video ON cvi_id = cvw_video_id
				LEFT JOIN work ON wrk_id = cvw_work_id
				LEFT JOIN boundary ON bou_id = cvw_boundary_id
				WHERE (cvw_work_id IS NOT NULL AND wrk_id IS NULL) OR (cvw_boundary_id IS NOT NULL AND bou_id IS NULL)"],
			'calculationPending' => ['Cálculos de lugares pendientes o con error', "SELECT cca_id AS Id,
					IFNULL(CONCAT(mtr_caption, ' ', mvr_caption), 'Lista de lugares') AS Caption
				FROM content_calculation
				LEFT JOIN metric_version ON mvr_id = cca_metric_version_id
				LEFT JOIN metric ON mtr_id = mvr_metric_id
				WHERE cca_status <> 'V' AND cca_kind IN ('places', 'values')"],
			'measureProposals' => ['Variables propuestas, a confirmar', "SELECT DISTINCT cme_id AS Id, cme_caption AS Caption
				FROM content_measure_category_source
				JOIN content_measure_category ON cmc_id = cms_measure_category_id
				JOIN content_measure ON cme_id = cmc_measure_id
				WHERE cms_status = 'P'"],
			'slideProposals' => ['Láminas propuestas', "SELECT csl_id AS Id, csl_text AS Caption FROM content_slide WHERE csl_status = 'P'"],
		];

		$result = [];
		foreach ($groups as $key => $group)
		{
			$items = App::Db()->fetchAll($group[1] . " ORDER BY Caption");
			if (count($items) > 0)
				$result[] = ['Key' => $key, 'Caption' => $group[0], 'Items' => $items];
		}
		Profiling::EndTimer();
		return $result;
	}
}
