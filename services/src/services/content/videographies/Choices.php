<?php

namespace helena\services\content\videographies;

/** Sorteos de la composición. Una síntesis ya vista conserva lo que le tocó mientras siga siendo válido. */
class Choices
{
	private Randomness $azar;
	private array $anteriores;
	private array $hechas = [];

	public function __construct(Randomness $azar, array $anteriores)
	{
		$this->azar = $azar;
		$this->anteriores = $anteriores;
	}

	public function Hechas(): array
	{
		return $this->hechas;
	}

	/** «validas»: las que se pueden conservar, cuando son más que las que entran al sorteo. */
	public function Elegir(string $asunto, array $opciones, ?array $validas = null): mixed
	{
		if ($validas === null)
			$validas = $opciones;
		// Se sortea siempre, aunque después no se use: así el resto de los sorteos no depende de lo que se conserva.
		$elegida = $this->azar->Elegir($opciones);
		if (isset($this->anteriores[$asunto]) && in_array($this->anteriores[$asunto], $validas))
			$elegida = $this->anteriores[$asunto];
		$this->hechas[$asunto] = $elegida;
		return $elegida;
	}

	/** Cada opción tiene su «peso» y un nombre en «campo», que es lo que se guarda. */
	public function ElegirPorPeso(string $asunto, array $opciones, string $campo, ?array $validas = null): array
	{
		if ($validas === null)
			$validas = $opciones;
		$elegida = $this->azar->ElegirPorPeso($opciones);
		if (isset($this->anteriores[$asunto]))
		{
			foreach ($validas as $valida)
			{
				if ($valida[$campo] === $this->anteriores[$asunto])
					$elegida = $valida;
			}
		}
		$this->hechas[$asunto] = $elegida[$campo];
		return $elegida;
	}

	public function EscenasAnteriores(string $plantilla): array
	{
		if (isset($this->anteriores['escenas'], $this->anteriores['plantilla']) && $this->anteriores['plantilla'] === $plantilla)
			return $this->anteriores['escenas'];
		return [];
	}

	public function AnotarEscenas(array $referencias): void
	{
		$this->hechas['escenas'] = $referencias;
	}
}
