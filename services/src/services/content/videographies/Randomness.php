<?php

namespace helena\services\content\videographies;

/** Sorteos repetibles: con la misma semilla se obtiene siempre la misma secuencia. */
class Randomness
{
	private int $estado;

	public function __construct(string $semilla)
	{
		$this->estado = hexdec(substr(md5($semilla), 0, 8));
	}

	public function Fraccion(): float
	{
		$this->estado = ($this->estado * 1103515245 + 12345) & 0x7fffffff;
		return $this->estado / 0x7fffffff;
	}

	public function Elegir(array $opciones): mixed
	{
		$posicion = min((int) floor($this->Fraccion() * count($opciones)), count($opciones) - 1);
		return array_values($opciones)[$posicion];
	}

	/** Cada opción tiene su «peso»; a mayor peso, más probabilidad. */
	public function ElegirPorPeso(array $opciones): mixed
	{
		$total = array_sum(array_column($opciones, 'peso'));
		$punto = $this->Fraccion() * $total;
		foreach ($opciones as $opcion)
		{
			$punto -= $opcion['peso'];
			if ($punto <= 0)
				return $opcion;
		}
		return end($opciones);
	}
}
