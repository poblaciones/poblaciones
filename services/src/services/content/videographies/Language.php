<?php

namespace helena\services\content\videographies;

use InvalidArgumentException;
use RuntimeException;

/** Convierte valores en expresiones y completa las frases de las fichas. No escribe cifras: la cifra exacta va en pantalla. */
class Language
{
	private const RENGLONES_MAXIMOS = 3;
	private const PALABRAS_DE_UN_TRAMO_BREVE = 3;
	private const PALABRAS_QUE_NO_CIERRAN = ['entre', 'en', 'de', 'desde', 'que', 'es', 'a', 'era', 'del', 'al', 'con', 'y'];
	private const PALABRAS_QUE_CONTINUAN = ['de', 'del', 'en', 'a', 'al', 'desde', 'entre', 'el', 'la', 'los', 'las', 'una', 'varios', 'varias'];
	private const PALABRAS_CON_ARTICULO = [
		'la' => ['Cuenca', 'Zona', 'Región', 'Region', 'Parte', 'Sede', 'Circunscripción', 'Jurisdicción', 'Alta', '1ra', '2da', '3ra', '4ta',
			'5ta', '6ta', '7ma', '8ba', '8va', '9na', '10ma', 'Puna', 'Pampa', 'región', 'Selva', 'Estepa', 'Patagonia'],
		'el' => ['Área', 'Distrito', 'Departamento', 'Departameto', 'Conurbano', 'Primer', 'Segundo', 'Tercer', 'Noroeste', 'Noreste', 'Delta',
			'Valle', 'Alto', 'Monte', 'Chaco', 'Espinal', 'clima'],
		'los' => ['Ríos', 'Distritos', 'Esteros', 'Bosques', 'Campos', 'Altos', '40'],
		'las' => ['Cuencas'],
	];
	private const LARGO_DE_RENGLON = 17;
	/** Tramos de porcentaje y su expresión. {u}: la unidad; {un}: «uno» o «una»; {los}: «los» o «las»; {pocos}: «pocos» o «pocas». */
	private const PROPORCIONES = [
		[2.5, 'muy {pocos} {u}', 'plural'],
		[4.5, '{un} de cada treinta {u}', 'singular'],
		[7.5, '{un} de cada veinte {u}', 'singular'],
		[11.3, '{un} de cada diez {u}', 'singular'],
		[13.5, '{un} de cada ocho {u}', 'singular'],
		[15.5, '{un} de cada siete {u}', 'singular'],
		[18.3, '{un} de cada seis {u}', 'singular'],
		[22.5, '{un} de cada cinco {u}', 'singular'],
		[27.5, '{un} de cada cuatro {u}', 'singular'],
		[31.5, 'tres de cada diez {u}', 'plural'],
		[36.0, 'un tercio de {los} {u}', 'singular'],
		[43.0, 'cuatro de cada diez {u}', 'plural'],
		[47.5, 'algo menos de la mitad de {los} {u}', 'singular'],
		[52.5, 'cerca de la mitad de {los} {u}', 'singular'],
		[57.0, 'algo más de la mitad de {los} {u}', 'singular'],
		[63.5, 'seis de cada diez {u}', 'plural'],
		[68.0, 'dos tercios de {los} {u}', 'plural'],
		[73.0, 'siete de cada diez {u}', 'plural'],
		[77.0, 'tres cuartas partes de {los} {u}', 'plural'],
		[84.0, 'ocho de cada diez {u}', 'plural'],
		[93.0, 'nueve de cada diez {u}', 'plural'],
		[97.0, 'más de nueve de cada diez {u}', 'plural'],
		[100.0, 'casi {todos} {los} {u}', 'plural'],
	];

	private const UNIDADES_MASCULINAS = ['hogares', 'habitantes'];

	private const NUMEROS_DE_DECADAS = [2 => 'dos', 3 => 'tres', 4 => 'cuatro', 5 => 'cinco'];

	private const NUMEROS_DE_ANIOS = [5 => 'cinco', 6 => 'seis', 7 => 'siete', 8 => 'ocho', 9 => 'nueve', 10 => 'diez', 11 => 'once',
		12 => 'doce', 13 => 'trece', 14 => 'catorce', 15 => 'quince'];

	private const ORDINALES = [2 => ['segundo', 'segunda'], 3 => ['tercer', 'tercera'], 4 => ['cuarto', 'cuarta'], 5 => ['quinto', 'quinta']];

	/** Devuelve la expresión y el número gramatical con que concuerda el predicado. */
	public static function Proporcion(float $porcentaje, string $unidad): array
	{
		$esMasculina = in_array($unidad, self::UNIDADES_MASCULINAS, true) || str_starts_with($unidad, 'adolescentes');
		$formas = ['{un}' => 'una', '{los}' => 'las', '{pocos}' => 'pocas', '{todos}' => 'todas', '{u}' => $unidad];
		if ($esMasculina)
			$formas = ['{un}' => 'uno', '{los}' => 'los', '{pocos}' => 'pocos', '{todos}' => 'todos', '{u}' => $unidad];
		foreach (self::PROPORCIONES as [$hasta, $expresion, $numero])
		{
			if ($porcentaje <= $hasta)
				return [strtr($expresion, $formas), $numero];
		}
		throw new InvalidArgumentException('El porcentaje ' . $porcentaje . ' está fuera de rango.');
	}

	public static function Periodo(string $desde, string $hasta): string
	{
		return 'En ' . mb_strtolower(self::Decadas($desde, $hasta));
	}

	/** Los intervalos de más de quince años se redondean a décadas. */
	public static function Decadas(string $desde, string $hasta): string
	{
		$anios = intval($hasta) - intval($desde);
		if (isset(self::NUMEROS_DE_ANIOS[$anios]))
			return self::ConMayuscula(self::NUMEROS_DE_ANIOS[$anios]) . ' años';
		return self::ConMayuscula(self::NUMEROS_DE_DECADAS[(int) round($anios / 10)]) . ' décadas';
	}

	/** Orden de magnitud de una cantidad de personas, para decirla sin la cifra: «miles de personas». */
	public static function Escala(int $cantidad): string
	{
		$escalas = [
			[1000, 'cientos de'], [2000, 'más de mil'], [10000, 'miles de'], [20000, 'más de diez mil'], [100000, 'decenas de miles de'],
			[200000, 'más de cien mil'], [1000000, 'cientos de miles de'], [2000000, 'más de un millón de'],
		];
		foreach ($escalas as [$hasta, $expresion])
		{
			if ($cantidad < $hasta)
				return $expresion . ' personas';
		}
		return 'varios millones de personas';
	}

	public static function Ordinal(int $puesto, string $genero): string
	{
		if ($genero === 'f')
			return self::ORDINALES[$puesto][1];
		return self::ORDINALES[$puesto][0];
	}

	public static function Singular(string $plural): string
	{
		$irregulares = ['regiones' => 'región', 'regiones sanitarias' => 'región sanitaria', 'regiones judiciales' => 'región judicial',
			'circunscripciones' => 'circunscripción', 'ecorregiones' => 'ecorregión', 'zonas climáticas' => 'zona climática',
			'localidades' => 'localidad', 'zonas' => 'zona'];
		if (isset($irregulares[$plural]))
			return $irregulares[$plural];
		return rtrim($plural, 's');
	}

	/** Artículo que pide el nombre de un territorio que no es un topónimo («la Cuenca del río Dulce»); vacío si no pide. */
	public static function ArticuloDe(string $nombre): string
	{
		$primera = strtok($nombre, ' ');
		foreach (self::PALABRAS_CON_ARTICULO as $articulo => $palabras)
		{
			if (in_array($primera, $palabras, true))
				return $articulo . ' ';
		}
		return '';
	}

	public static function ConMayuscula(string $texto): string
	{
		return mb_strtoupper(mb_substr($texto, 0, 1)) . mb_substr($texto, 1);
	}

	/** Completa una frase con sus variables. */
	public static function Completar(string $frase, array $variables): string
	{
		$texto = preg_replace_callback('/\{(\w+)\}/u', fn($hallazgo) => self::Variable($hallazgo[1], $variables, $frase), $frase);
		return self::ConMayuscula(self::Contraer($texto));
	}

	/** Las partes de una oración que se graban por separado: los textos fijos y los variables, unidos cuando solos sonarían cortados. */
	public static function Tramos(string $frase, array $variables): array
	{
		$tramos = [];
		foreach (preg_split('/(\{\w+\})/u', $frase, -1, PREG_SPLIT_DELIM_CAPTURE) as $parte)
		{
			if (preg_match('/^\{(\w+)\}$/u', $parte, $hallazgo))
				$parte = self::Variable($hallazgo[1], $variables, $frase);
			$parte = trim($parte, ' ,:.');
			$ultimo = count($tramos) - 1;
			if ($parte !== '' && $ultimo >= 0 && self::VanJuntos($tramos[$ultimo], $parte))
				$tramos[$ultimo] .= ' ' . $parte;
			elseif ($parte !== '')
				$tramos[] = $parte;
		}
		$ultimo = count($tramos) - 1;
		if ($ultimo > 0 && !str_contains($tramos[$ultimo], ' '))
			$tramos[$ultimo - 1] .= ' ' . array_pop($tramos);
		$texto = rtrim(self::Completar($frase, $variables), '.');
		if (count($tramos) > 1 && self::ElFinalContinua($texto, end($tramos)))
			return [$texto];
		return $tramos;
	}

	/** «Las viviendas | de la localidad» no admite empalme al final de la oración: sin silencio suena pegado y con silencio, como una pausa. */
	private static function ElFinalContinua(string $texto, string $final): bool
	{
		$anterior = rtrim(mb_substr($texto, 0, -mb_strlen($final)));
		$hayPausa = preg_match('/[,:]$/', $anterior) === 1;
		return !$hayPausa && in_array(mb_strtolower(strtok($final, ' ')), self::PALABRAS_QUE_CONTINUAN, true);
	}

	private static function VanJuntos(string $anterior, string $siguiente): bool
	{
		$palabras = explode(' ', mb_strtolower($anterior));
		$esBreve = count($palabras) <= self::PALABRAS_DE_UN_TRAMO_BREVE;
		$quedaAbierto = count($palabras) === 1 || ($esBreve && in_array(end($palabras), self::PALABRAS_QUE_NO_CIERRAN, true));
		return $quedaAbierto || preg_match('/^(\d{4}|y)$/', $siguiente) === 1;
	}

	private static function Variable(string $nombre, array $variables, string $frase): string
	{
		if (isset($variables[$nombre]))
			return $variables[$nombre];
		$enMinuscula = mb_strtolower(mb_substr($nombre, 0, 1)) . mb_substr($nombre, 1);
		if (isset($variables[$enMinuscula]))
			return self::ConMayuscula($variables[$enMinuscula]);
		throw new RuntimeException('Falta la variable «' . $nombre . '» para la frase «' . $frase . '».');
	}

	private static function Contraer(string $texto): string
	{
		return preg_replace(['/\bde el (?=\p{L})/u', '/\ba el (?=\p{Ll})/u'], ['del ', 'al '], $texto);
	}

	public static function Numero(float $valor, int $decimales = 0): string
	{
		return str_replace('-', '−', number_format($valor, $decimales, ',', '.'));
	}

	/** Reparte un título en renglones parejos, con la menor cantidad que permita un cuerpo de letra grande. */
	public static function Renglones(string $titulo): array
	{
		$palabras = explode(' ', $titulo);
		$mejor = [$titulo];
		for ($cantidad = 1; $cantidad <= min(self::RENGLONES_MAXIMOS, count($palabras)); $cantidad++)
		{
			$candidato = self::Repartir($palabras, $cantidad);
			if (self::Desajuste($candidato) < self::Desajuste($mejor))
				$mejor = $candidato;
			if (self::Desajuste($mejor) <= self::LARGO_DE_RENGLON)
				return $mejor;
		}
		return $mejor;
	}

	/** Largo del renglón más extenso, con un recargo por cada renglón que termina en una palabra que pide continuación. */
	private static function Desajuste(array $renglones): int
	{
		$colgantes = 0;
		foreach (array_slice($renglones, 0, -1) as $renglon)
		{
			$palabras = explode(' ', $renglon);
			if (in_array(mb_strtolower(end($palabras)), ['de', 'del', 'la', 'el', 'lo', 'en', 'y', 'a', 'los', 'las', 'con', 'por'], true))
				$colgantes++;
		}
		return max(array_map('mb_strlen', $renglones)) + 12 * $colgantes;
	}

	private static function Repartir(array $palabras, int $cantidad): array
	{
		if ($cantidad === 1)
			return [implode(' ', $palabras)];
		$mejor = null;
		for ($corte = 1; $corte <= count($palabras) - $cantidad + 1; $corte++)
		{
			$renglones = array_merge([implode(' ', array_slice($palabras, 0, $corte))], self::Repartir(array_slice($palabras, $corte), $cantidad - 1));
			if ($mejor === null || self::Desajuste($renglones) < self::Desajuste($mejor))
				$mejor = $renglones;
		}
		return $mejor;
	}
}
