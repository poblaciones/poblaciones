<?php

namespace helena\classes\help;

use minga\framework\IO;
use minga\framework\PublicException;

/**
 * Un zip con lo editado en el sitio desde la última publicación, para volcarlo a las fuentes. Trae los archivos
 * nuevos o modificados en `help/` y, si hubo eliminaciones, sus rutas en `help_eliminados.txt`.
 */
final class HelpExport
{
	private HelpPublication $publication;

	public function __construct(HelpPublication $publication)
	{
		$this->publication = $publication;
	}

	/**
	 * @return string La ubicación temporal del zip.
	 */
	public function CreateZip() : string
	{
		$changed = $this->publication->Changed();
		$removed = $this->publication->Removed();
		if (count($changed) == 0 && count($removed) == 0)
			throw new PublicException('No hay cambios en la ayuda desde la última publicación.');

		$target = IO::GetTempFilename() . '.zip';
		$zip = new \ZipArchive();
		if ($zip->open($target, \ZipArchive::CREATE | \ZipArchive::OVERWRITE) !== true)
			throw new \RuntimeException('No se pudo crear el archivo de la ayuda.');
		foreach (array_keys($changed) as $path)
		{
			$zip->addFile($this->publication->ContentFolder() . '/' . $path, 'help/' . $path);
		}
		if (count($removed) > 0)
			$zip->addFromString('help_eliminados.txt', 'help/' . implode("\r\nhelp/", $removed) . "\r\n");
		if ($zip->close() == false)
			throw new \RuntimeException('No se pudo escribir el archivo de la ayuda.');
		return $target;
	}
}
