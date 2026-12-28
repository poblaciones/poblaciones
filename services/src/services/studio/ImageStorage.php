<?php

namespace helena\services\studio;

use helena\services\content\MediaStorage;
use minga\framework\Image;
use minga\framework\IO;
use minga\framework\PublicException;

class ImageStorage
{
	private const EXTENSIONS = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png'];

	/** Guarda una imagen recibida como data URL, reducida si supera el ancho máximo. Devuelve la ruta relativa. */
	public static function StoreDataUrl(string $dataUrl, string $folder, string $name, int $maxWidth) : string
	{
		if (preg_match('#^data:image/(jpeg|png);base64,#', $dataUrl) !== 1)
			throw new PublicException('La imagen debe ser JPG o PNG.');
		$content = base64_decode(substr($dataUrl, strpos($dataUrl, ',') + 1), true);
		if ($content === false)
			throw new PublicException('La imagen está incompleta.');

		$temporary = IO::GetTempFilename();
		file_put_contents($temporary, $content);
		return self::StoreFile($temporary, $folder, $name, $maxWidth);
	}

	/** Consume el archivo de origen. */
	public static function StoreFile(string $sourceFile, string $folder, string $name, int $maxWidth) : string
	{
		$size = getimagesize($sourceFile);
		if ($size === false || !array_key_exists($size[2], self::EXTENSIONS))
			throw new PublicException('La imagen debe ser JPG o PNG.');
		$extension = self::EXTENSIONS[$size[2]];

		$typed = $sourceFile . '.' . $extension;
		rename($sourceFile, $typed);
		if ($size[0] > $maxWidth)
			Image::Resize($typed, $maxWidth, 0, $typed);
		return MediaStorage::FromProjectStorage()->Store($typed, $folder, $name, $extension);
	}
}
