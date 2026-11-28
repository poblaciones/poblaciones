<?php

namespace helena\classes\settings;

use helena\classes\App;
use minga\framework\Arr;
use minga\framework\Str;
use minga\framework\Request;
use minga\framework\Context;

class MapSettings
{
	const OPENFREEMAP_ATTRIBUTION =
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' href='https://openfreemap.org'>© OpenFreeMap</a> " .
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' href='https://www.openmaptiles.org/'>© OpenMapTiles</a> " .
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' href='https://www.openstreetmap.org/copyright'>© OSM</a>";

	const CARTO_ATTRIBUTION =
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' href='https://www.openstreetmap.org/copyright'>© OSM</a> " .
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' style='padding-right: 37px' href='https://carto.com/attributions'>© CARTO</a>" .
		"<a class='copyrightText copyright exp-hiddable-unset' target='_blank' href='https://carto.com/attributions'>" .
				"<svg xmlns='http://www.w3.org/2000/svg' width='46' height='18' viewBox='0 0 230 90' style='
						position: absolute;
						right: -8px;
						bottom: 3px;
				'>
					<title>
						CARTO-logo-positive
					</title>
					<g fill='#162945' fill-rule='evenodd'>
						<circle cx='185' cy='45' r='45' opacity='.1'></circle>
						<path d='M14.8 59.954c6.315 0 9.964-2.747 12.67-6.478l-5.986-4.264c-1.722 2.09-3.485 3.485-6.478 3.485-4.018 0-6.847-3.362-6.847-7.667v-.082c0-4.182 2.828-7.626 6.846-7.626 2.747 0 4.633 1.353 6.273 3.362l5.985-4.633c-2.542-3.484-6.314-5.944-12.177-5.944C6.396 30.106 0 36.666 0 45.03v.082c0 8.57 6.6 14.842 14.8 14.842zm26.212-.574h8.323l2.05-5.166h11.11l2.05 5.166h8.53l-12.22-28.905H53.19L41.01 59.38zm12.71-11.357l3.24-8.118 3.197 8.118H53.72zm34.84 11.357h7.954v-8.692h3.526l5.78 8.692h9.144l-6.847-10.004c3.566-1.517 5.903-4.428 5.903-8.856v-.082c0-2.83-.86-5.002-2.542-6.683-1.926-1.927-4.96-3.075-9.347-3.075h-13.57v28.7zm7.954-14.924v-6.93h5.248c2.624 0 4.305 1.15 4.305 3.445v.083c0 2.09-1.6 3.403-4.265 3.403h-5.29zm41.236 14.924V37.65h-8.57v-6.97h25.134v6.97h-8.61v21.73h-7.954zM185 60c-8.284 0-15-6.716-15-15 0-8.284 6.716-15 15-15 8.284 0 15 6.716 15 15 0 8.284-6.716 15-15 15z'></path>
					</g>
				</svg>" .
		"</a>";

	public $DefaultClippingRegion = '';

	public $LabelsBlockSize = 6;
	public $TileDataBlockSize = 4;

	public $CurrentCountryId = 7314;

	public $UseDataTileBlocks = false;
	public $UseLabelTileBlocks = true;
	public $UseLightMap = false;
	public $UsePerimeter = false;
	public $ContentServerWorks = [];
	public $BasemapMetrics = [];
	public $BoundaryRecommendationExclusions = [];
	public $MetricsFavoritesExclusions = [];

	public $Rasters = [];
	public $ElevationUrl = null;
	public $ShortUrlPattern = null;

	public $UseCalculated = true;

	public $UseDeckgl = true;

	public $UseCompareSeries = true;
	public $UseUploadFromMap = false;

	public $isOWSEnabled = false;

	public $UseMultiselect = true;
	public $DefaultPivotBoundaryId = null;
	public $DefaultPivotSubBoundaryId = null;
	public $DefaultPivotSubSubBoundaryId = null;

	public $UsePivot = false;
	public $UseNewMenu = false;
	public $UseGap = false;

	public $UseGradients = false;
	public $UseTextures = false;
	public $UseFavorites = false;

	public $UseAnnotations = false;

	public $BasemapUrls = [];
	public $BasemapAttributions = [];

	public $UseEmbedding = true;
	public $UseUrbanity = true;

	public $UseCharts = true;

	public $NAAN = null;

	public $MapsAPI = "leaflet";

	public $MaxQueueRequests = 5;
	public $MaxStaticQueueRequests = 10;

	public $GoogleGeocodingArea = '';
	public $GoogleMapsApi = "quarterly";

	// REMOVE
	public $LearnResources = [];

	public $SignatureSuffix = null;
	public $ExplicitRegionSearchResults = [];

	public $OwnerLogo = [ 'Name' => '', 'Image' => '', 'Url' => ''];


	public $Autocomplete = ['capital buenos aires' => 'la plata',
													'capital chaco' => 'resistencia', 'capital chubut' => 'trelew',
													'capital entre ríos' => 'paraná', 'capital entre rios' => 'paraná',
													'capital formosa' => 'formosa', 'capital jujuy' => 'san salvador de jujuy',
													'capital misiones' => 'posadas', 'capital neuquén' => 'municipios neuquén',
													'capital neuquen' => 'municipios neuquén', 'capital río negro' => 'viedma',
													'capital rio negro' => 'viedma', 'capital santa cruz' => 'río gallegos',
													'capital tierra del fuego' => 'ushuaia',
													'buenos aires capital' => 'la plata',
													'chaco capital' => 'resistencia', 'chubut capital' => 'trelew',
													'entre ríos capital' => 'paraná', 'entre rios capital' => 'paraná',
													'formosa capital' => 'formosa', 'jujuy capital' => 'san salvador de jujuy',
													'misiones capital' => 'posadas', 'neuquén capital' => 'municipios neuquén',
													'neuquen capital' => 'municipios neuquén', 'río negro capital' => 'viedma',
													'rio negro capital' => 'viedma', 'santa cruz capital' => 'río gallegos',
													'tierra del fuego capital' => 'ushuaia',
													'capital federal' => 'ciudad autónoma de buenos aires',
													'provincia buenos aires' => 'provincia buenos aires -colorado',
													'clubes' => 'club'
													];
	public $Stopwords = ['de', 'numero', 'número'];

	public $DefaultRelocateLocation = ['Lat' => -34.511498, 'Lon' => -63.903948];



	public function __construct()
	{
		$this->SetCartoBasemaps();
	}

	public function RegisterMultiServer($validServers, $homeUrl = null)
	{
		$current = Arr::IndexOf($validServers, "https://" . Request::Host());
		if ($current == -1)
			$current = Arr::IndexOf($validServers, "http://" . Request::Host());

		$server = $validServers[($current !== -1 ? $current : 0)];
		if ($current > 0)
			App::Settings()->Map()->SignatureSuffix = Request::Subdomain();

		// Servidor
		Context::Settings()->Servers()->RegisterServers($server, $homeUrl);
	}
	public function SetCartoBasemaps()
	{
		$this->BasemapUrls = [
			'roadmap' => "https://a.basemaps.cartocdn.com/light_all/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'roadmap_no_labels' => "https://a.basemaps.cartocdn.com/light_nolabels/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'colored' => "https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'colored_no_labels' => "https://a.basemaps.cartocdn.com/rastertiles/voyager_nolabels/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'roadmap_only_labels' => "https://a.basemaps.cartocdn.com/rastertiles/voyager_only_labels/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'satellite' => "https://{s}.google.com/vt/lyrs=s&x={x}&y={y}&z={z}"
			];

		$this->BasemapAttributions = [
			'roadmap' => self::CARTO_ATTRIBUTION,
			'roadmap_no_labels' => self::CARTO_ATTRIBUTION,
			'roadmap_only_labels' => self::CARTO_ATTRIBUTION,
			'colored' => self::CARTO_ATTRIBUTION,
			'colored_no_labels' => self::CARTO_ATTRIBUTION,
			'satellite' => ''
		];
	}


	public function SetCartoVectorBasemaps()
	{
		$this->BasemapUrls = [
			'roadmap' => "https://basemaps.cartocdn.com/gl/positron-gl-style/style.json?key=YOUR_KEY",
			'roadmap_no_labels' => "https://basemaps.cartocdn.com/gl/positron-gl-style/style.json?key=YOUR_KEY",
			'colored' => "https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json?key=YOUR_KEY",
			'colored_no_labels' => "https://basemaps.cartocdn.com/gl/voyager-gl-style/style.json?key=YOUR_KEY",
			'roadmap_only_labels' => "https://a.basemaps.cartocdn.com/rastertiles/voyager_only_labels/{z}/{x}/{y}@2x.png?key=YOUR_KEY",
			'satellite' => "https://{s}.google.com/vt/lyrs=s&x={x}&y={y}&z={z}"
			];

		$this->BasemapAttributions = [
			'roadmap' => self::CARTO_ATTRIBUTION,
			'roadmap_no_labels' => self::CARTO_ATTRIBUTION,
			'roadmap_only_labels' => self::CARTO_ATTRIBUTION,
			'colored' => self::CARTO_ATTRIBUTION,
			'colored_no_labels' => self::CARTO_ATTRIBUTION,
			'satellite' => ''
		];
	}

	public function SetOpenTilesBasemaps()
	{
		$this->BasemapUrls = [
			'roadmap' => 'https://tiles.openfreemap.org/styles/positron',
			'roadmap_no_labels' => 'https://tiles.openfreemap.org/styles/positron',
			'roadmap_only_labels' => 'https://tiles.openfreemap.org/styles/positron',
			'colored' => 'https://tiles.openfreemap.org/styles/bright',
			'colored_no_labels' => 'https://tiles.openfreemap.org/styles/bright',
			'satellite' => "https://{s}.google.com/vt/lyrs=s&x={x}&y={y}&z={z}"
		];

		$this->BasemapAttributions = [
			'roadmap' => self::OPENFREEMAP_ATTRIBUTION,
			'roadmap_no_labels' => self::OPENFREEMAP_ATTRIBUTION,
			'roadmap_only_labels' => self::OPENFREEMAP_ATTRIBUTION,
			'colored' => self::OPENFREEMAP_ATTRIBUTION,
			'colored_no_labels' => self::OPENFREEMAP_ATTRIBUTION,
			'satellite' => ''
		];
	}

	public function SetBasemapUrlsKey($key)
	{
		foreach($this->BasemapUrls as $map => $value)
			$this->BasemapUrls[$map] = Str::Replace($this->BasemapUrls[$map], "YOUR_KEY", $key);
	}
}
