<?php

namespace helena\classes\help;

use minga\framework\IO;

/** Pases de un solo uso con los que el servidor cáscara, que no tiene sesión de usuario, confirma ante el transaccional quién pide editar la ayuda o ver sus estadísticas. Se guarda solo el hash de cada pase. */
final class HelpTokens
{
	public const EditPurpose = 'edit';
	public const StatisticsPurpose = 'statistics';
	public const LifetimeSeconds = 120;

	private string $folder;

	public function __construct(string $folder)
	{
		$this->folder = rtrim($folder, '/');
	}

	public function Issue(string $user, string $purpose, int $now) : string
	{
		IO::EnsureExists($this->folder);
		$this->DeleteExpired($now);
		$token = bin2hex(random_bytes(32));
		$content = json_encode(['user' => $user, 'purpose' => $purpose, 'expires' => $now + self::LifetimeSeconds]);
		if (file_put_contents($this->File($token), $content, LOCK_EX) === false)
			throw new \RuntimeException('No se pudo emitir el pase de la ayuda.');
		return $token;
	}

	/**
	 * @return string El usuario del pase, o vacío si no existe, venció o es de otro uso. El pase deja de valer.
	 */
	public function Consume(string $token, string $purpose, int $now) : string
	{
		$file = $this->File($token);
		if (file_exists($file) == false)
			return '';
		$content = json_decode((string)file_get_contents($file), true);
		if (unlink($file) == false)
			return '';
		if ($content['purpose'] != $purpose || $content['expires'] < $now)
			return '';
		return $content['user'];
	}

	private function DeleteExpired(int $now) : void
	{
		foreach (glob($this->folder . '/*.json') as $file)
		{
			if (filemtime($file) < $now - self::LifetimeSeconds)
				unlink($file);
		}
	}

	private function File(string $token) : string
	{
		return $this->folder . '/' . hash('sha256', $token) . '.json';
	}
}
