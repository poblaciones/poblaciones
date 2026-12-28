<?php

namespace helena\services\content\slides;

/** Una lámina antes de guardarse: plantilla, cifras y datos del dibujo. */
class SlideRecipe
{
	public const TYPE_QUESTION = 'question';
	public const TYPE_AMOUNT = 'amount';
	public const TYPE_SHARE = 'share';
	public const TYPE_PERIODS = 'periods';
	public const TYPE_NAMES = 'names';
	public const TYPE_BANDS = 'bands';
	public const TYPE_CHANGE = 'change';
	public const TYPE_TERRITORY = 'territory';
	public const TYPE_PRESENTATION = 'presentation';
	public const TYPE_MANUAL = 'manual';

	public string $Type;
	public string $Template;
	public array $Slots = [];
	public string $Detail = '';
	public array $Drawing = [];
	/** Lo que distingue a la lámina sin contar sus cifras ni su edición. */
	public array $Identity = [];
	public string $Edition = '';
	/** Indicador, edición, nivel y variable de los que sale. */
	public array $Source = [];

	public function __construct(string $type, string $template)
	{
		$this->Type = $type;
		$this->Template = $template;
	}

	public function Text() : string
	{
		return SlidePhrases::Fill($this->Template, $this->Slots);
	}

	public function Warning() : ?string
	{
		if ($this->Type !== self::TYPE_PRESENTATION && mb_strlen($this->Text()) > SlidePhrases::MAX_PHRASE_LENGTH)
			return 'La frase supera los ' . SlidePhrases::MAX_PHRASE_LENGTH . ' caracteres.';
		return null;
	}

	/** Cambia si cambian el tipo, las categorías o la edición; no si cambian las cifras. */
	public function Hash() : string
	{
		return sha1(json_encode([$this->IdentityKey(), $this->Edition], JSON_UNESCAPED_UNICODE));
	}

	public function IdentityKey() : string
	{
		return self::KeyOf($this->Type, $this->Identity);
	}

	public static function KeyOf(string $type, array $identity) : string
	{
		return $type . ':' . json_encode($identity, JSON_UNESCAPED_UNICODE);
	}

	public function ToArray() : array
	{
		return ['Type' => $this->Type, 'Template' => $this->Template, 'Slots' => $this->Slots, 'Detail' => $this->Detail,
			'Drawing' => $this->Drawing, 'Identity' => $this->Identity, 'Edition' => $this->Edition];
	}
}
