<?php

namespace helena\classes\settings;

/** Ajustes de /content y /studio. Se asignan en config/settings.php, con App::Settings()->Content(). */
class ContentSettings
{
	public bool $Enabled = false;

	// Con el sitio habilitado, sus páginas solo las ve quien tiene permisos globales (lector, editor o administrador).
	public bool $OnlyForAdministrators = false;

	public string $BasePath = '/content';

	// Dirección de storage/content. Conviene que la publique el servidor web; si no, la entrega PHP.
	public string $MediaUrl = '/media';

	// Copias de storage/content en otros servidores. El navegador elige una y, si falla, vuelve a MediaUrl.
	public array $MediaMirrorUrls = [];

	public int $MaxStorageGB = 5;

	public string $CountryName = '';

	public string $ReferenceMeasure = 'poblacion';

	public int $MinPopulation = 500;

	public int $MinHouseholds = 120;

	public array $ComparableAreaRange = [0.72, 1.38];

	public array $ComparableGrowthRange = [-0.035, 0.12];

	public int $SlidesPerDay = 12;

	// Destino del formulario de contacto. Vacío: se usa Mail()->NotifyAddress y, si tampoco está, el formulario no se muestra.
	public string $ContactEmail = '';

	public string $MailingListAddress = '';
}
