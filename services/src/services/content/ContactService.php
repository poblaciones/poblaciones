<?php

namespace helena\services\content;

use helena\classes\annotations\ArithmeticChallenge;
use helena\classes\App;
use helena\services\mcp\McpRateLimiter;
use minga\framework\Context;
use minga\framework\IO;
use minga\framework\Mail;
use minga\framework\PhpSession;
use minga\framework\PublicException;
use minga\framework\Request;
use minga\framework\Profiling;

/** Formulario de contacto del sitio: sin cuenta, con verificación contra automatismos y límite por dirección. */
class ContactService
{
	public const MAXIMUM_PER_HOUR = 5;
	private const CHALLENGE_KEY = 'content_contact_challenge';
	private const MAXIMUM_NAME = 100;
	private const MAXIMUM_EMAIL = 150;
	private const MAXIMUM_MESSAGE = 4000;

	/** Sin destino configurado el formulario no se muestra. */
	public function GetForm() : array
	{
		if (App::Settings()->Content()->ContactEmail === '')
			return ['Available' => false, 'Question' => ''];
		$challenge = ArithmeticChallenge::Random();
		PhpSession::SetSessionValue(self::CHALLENGE_KEY, $challenge->ToArray());
		return ['Available' => true, 'Question' => $challenge->Question()];
	}

	public function Send(string $name, string $email, string $message, string $answer) : void
	{
		Profiling::BeginTimer();
		$destination = App::Settings()->Content()->ContactEmail;
		if ($destination === '')
			throw new PublicException('El formulario de contacto no está disponible.');
		$name = self::ReadField($name, 'El nombre', self::MAXIMUM_NAME);
		$email = self::ReadField($email, 'El correo', self::MAXIMUM_EMAIL);
		$message = self::ReadField($message, 'El mensaje', self::MAXIMUM_MESSAGE);
		if (filter_var($email, FILTER_VALIDATE_EMAIL) === false)
			throw new PublicException('El correo indicado no es válido.');
		$this->CheckChallenge($answer);
		$this->CheckSenderLimit();

		$mail = new Mail();
		$mail->to = $destination;
		$mail->replyTo = $email;
		$mail->replyToCaption = $name;
		$mail->subject = 'Consulta desde el sitio de Poblaciones';
		$mail->message = '<p><strong>' . htmlspecialchars($name) . '</strong> (' . htmlspecialchars($email) . ')</p><p>'
			. nl2br(htmlspecialchars($message)) . '</p>';
		$mail->Send();
		Profiling::EndTimer();
	}

	private static function ReadField(string $value, string $label, int $maximum) : string
	{
		$value = trim($value);
		if ($value === '')
			throw new PublicException($label . ' es obligatorio.');
		if (mb_strlen($value) > $maximum)
			throw new PublicException($label . ' supera la longitud permitida.');
		return $value;
	}

	// Cada desafío sirve para un solo envío.
	private function CheckChallenge(string $answer) : void
	{
		$challenge = ArithmeticChallenge::FromArray(PhpSession::GetSessionValue(self::CHALLENGE_KEY, null));
		if ($challenge === null)
			throw new PublicException('La verificación venció. Solicite una nueva.');
		PhpSession::SetSessionValue(self::CHALLENGE_KEY, null);
		if (!$challenge->Accepts($answer))
			throw new PublicException('La respuesta de la verificación no es correcta.');
	}

	private function CheckSenderLimit() : void
	{
		$folder = Context::Paths()->GetStorageCaches() . '/contact';
		IO::EnsureExists($folder);
		$hour = intval(time() / 3600);
		$count = McpRateLimiter::RegisterCall($folder . '/' . sha1(Request::IP()) . '.txt', $hour);
		if ($count > self::MAXIMUM_PER_HOUR)
			throw new PublicException('Se superó la cantidad de mensajes permitida por hora. Intente más tarde.');
	}
}
