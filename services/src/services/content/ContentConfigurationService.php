<?php

namespace helena\services\content;

use helena\classes\App;
use helena\db\content\PlaceModel;
use helena\services\common\BaseService;
use minga\framework\Context;
use minga\framework\Profiling;

class ContentConfigurationService extends BaseService
{
	public function GetConfiguration() : array
	{
		Profiling::BeginTimer();
		$settings = App::Settings()->Content();
		$ret = [
			'CountryName' => $settings->CountryName,
			'MediaUrl' => $settings->MediaUrl,
			'MediaMirrorUrls' => $settings->MediaMirrorUrls,
			'GoogleAnalyticsKey' => Context::Settings()->Keys()->GoogleAnalyticsKey,
			'Topics' => $this->GetTopics(),
			'VideoTypes' => $this->GetVideoTypes(),
			'Links' => $this->GetLinks(),
			'PlaceLevels' => (new PlaceModel())->Levels(),
			'Signature' => $this->GetSignature(),
		];
		Profiling::EndTimer();
		return $ret;
	}

	private function GetTopics() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT lgr_id AS Id, lgr_caption AS Caption, IFNULL(lgr_short_caption, lgr_caption) AS ShortCaption,
				lgr_slug AS Slug, lgr_palette AS Palette, lgr_icon AS Icon
			FROM metric_group WHERE lgr_slug IS NOT NULL ORDER BY lgr_order, lgr_caption");
		Profiling::EndTimer();
		return $result;
	}

	private function GetVideoTypes() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT cvt_id AS Id, cvt_caption AS Caption, cvt_caption_plural AS CaptionPlural, cvt_slug AS Slug
			FROM content_video_type ORDER BY cvt_order");
		Profiling::EndTimer();
		return $result;
	}

	private function GetLinks() : array
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchAll("SELECT clk_block AS Block, clk_caption AS Caption, clk_url AS Url, clk_icon AS Icon,
				clk_metric_group_id AS TopicId, clk_summary AS Summary
			FROM content_link ORDER BY clk_block, clk_order, clk_id");
		Profiling::EndTimer();
		return $result;
	}

	// Las respuestas del sitio cambian al editar contenidos y al recalcular lugares.
	// Tiene que ser un entero: es el parámetro «w» de las respuestas en caché.
	private function GetSignature() : int
	{
		Profiling::BeginTimer();
		$versions = App::Db()->fetchAllColumn("SELECT ver_value FROM version
			WHERE ver_name IN ('CONTENT_EDIT', 'CONTENT_PLACES', 'CONTENT_SLIDES', 'CONTENT_VIDEOGRAPHIES')");
		$signature = self::SignatureOf($versions);
		Profiling::EndTimer();
		return $signature;
	}

	/** La suma no desborda y, como las versiones solo crecen, no repite un valor anterior. */
	public static function SignatureOf(array $versions) : int
	{
		return array_sum(array_map('intval', $versions));
	}
}
