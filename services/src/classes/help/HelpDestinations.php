<?php

namespace helena\classes\help;

/** Pantallas enlazables con `goto`; las rutas son relativas al servidor principal. */
final class HelpDestinations
{
	private const Destinations = [
		'map' => ['text' => 'Ir al mapa', 'path' => '/map'],
		'cartographies' => ['text' => 'Ir a mis cartografías', 'path' => '/users'],
		'register' => ['text' => 'Ir al registro de usuarios', 'path' => '/authenticate/register'],
	];

	/**
	 * @return string[]
	 */
	public function Keys() : array
	{
		return array_keys(self::Destinations);
	}

	public function Has(string $key) : bool
	{
		return isset(self::Destinations[$key]);
	}

	public function Text(string $key) : string
	{
		return $this->Get($key)['text'];
	}

	public function Path(string $key) : string
	{
		return $this->Get($key)['path'];
	}

	private function Get(string $key) : array
	{
		if ($this->Has($key) == false)
			throw new \InvalidArgumentException('El destino de ayuda «' . $key . '» no existe.');
		return self::Destinations[$key];
	}
}
