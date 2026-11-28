<?php

namespace helena\services\frontend;

use helena\services\common\BaseService;
use helena\classes\App;
use helena\classes\Paths;
use minga\framework\PublicException;
use minga\framework\ErrorException;

class VectorService extends BaseService
{
	public function GetMvtTile(int $x, int $y, int $z, string $layer): ?array
	{
		$mbtilesPath = $this->resolveMbtilesPath($layer);
		$tmsY = (1 << $z) - 1 - $y;
		try {
			$db = new \PDO('sqlite:' . $mbtilesPath);
			$db->setAttribute(\PDO::ATTR_ERRMODE, \PDO::ERRMODE_EXCEPTION);
			$sql = 'SELECT tile_data FROM tiles
				 WHERE zoom_level = :z AND tile_column = :x AND tile_row = :y';
			$stmt = $db->prepare($sql);
			$stmt->bindValue(':z', $z, \PDO::PARAM_INT);
			$stmt->bindValue(':x', $x, \PDO::PARAM_INT);
			$stmt->bindValue(':y', $tmsY, \PDO::PARAM_INT);

			$stmt->execute();

			$tile = $stmt->fetchColumn();
		} catch (\Exception $e) {
			throw new ErrorException('Error al acceder al MBTiles: ' . $e->getMessage() . '<p>' . $mbtilesPath);
		}

		if (!$tile) {
			return null;
		}

		// ogr2ogr con COMPRESS=YES deja cada tile gzipeado dentro del blob.
		// Se descomprime acá y se sirve el .pbf crudo: evita depender de que
		// el cliente/proxy interprete bien el header Content-Encoding, y deja
		// que la compresión de transporte (si el servidor web la tiene
		// habilitada) la maneje de forma transparente.
		if (substr($tile, 0, 2) === "\x1f\x8b") {
			$tile = gzdecode($tile);
		}

		return [
			'data' => $tile,
			'mime' => 'application/x-protobuf',
		];
	}

	// ------------------------------------------------------------------

	private function resolveMbtilesPath(string $layer): string
	{
		$vectors = App::Settings()->Map()->Vectors;
		$path = Paths::GetRasterFolder() . '/';

		foreach ($vectors as $vector) {
			if (
				isset($vector['Type'], $vector['Name'], $vector['File']) &&
				$vector['Type'] === 'Mbtiles' &&
				$vector['Name'] === $layer
			) {
				return $path . $vector['File'];
			}
		}

		throw new PublicException("No se encontró un vector de tipo Mbtiles con nombre '$layer'.");
	}
}
