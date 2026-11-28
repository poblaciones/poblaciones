<?php

namespace helena\services\annotations;

use helena\classes\App;
use helena\classes\Links;
use helena\classes\Session;
use helena\classes\annotations\AnnotationExporter;
use helena\classes\annotations\AnnotationItemData;
use helena\classes\annotations\AnonymousRateLimit;
use helena\classes\annotations\ReceivedStatus;
use helena\classes\annotations\ReceptionPolicy;
use helena\db\annotations\ReceivedItemModel;
use helena\db\annotations\ReceptionPolicyModel;
use helena\services\backoffice\publish\PublishDataTables;
use minga\framework\Log;
use minga\framework\Mail;
use minga\framework\Profiling;
use minga\framework\PublicException;
use minga\framework\Request;

// Recepción de comentarios de una cartografía. Los métodos de visitantes reciben el id publicado (con shard);
// los de administración, el id de borrador.
class ReceptionService
{
	private const MAX_CONTACT_NAME = 100;
	private const MAX_CONTACT_EMAIL = 150;

	private ReceptionPolicyModel $policies;
	private ReceivedItemModel $received;

	public function __construct()
	{
		$this->policies = new ReceptionPolicyModel();
		$this->received = new ReceivedItemModel();
	}

	public function GetPolicy(int $draftWorkId): array
	{
		return $this->policies->Get($draftWorkId)->ToArray();
	}

	public function SavePolicy(int $draftWorkId, $data): array
	{
		$policy = ReceptionPolicy::FromClient($data);
		$this->policies->Save($draftWorkId, $policy);
		return $policy->ToArray();
	}

	// Lo que el visor necesita para mostrar el botón «Comentar» y, a quienes administran, el buzón.
	public function GetViewerInfo(int $publishedWorkId): array
	{
		$draftWorkId = PublishDataTables::Unshardify($publishedWorkId);
		$policy = $this->policies->Get($draftWorkId);
		$canSeeReceived = false;
		if ($policy->Enabled())
			$canSeeReceived = Session::IsAuthenticated() && Session::IsWorkAdministrator($draftWorkId);
		return ['Enabled' => $policy->Enabled(), 'Types' => $policy->Types(), 'CanSeeReceived' => $canSeeReceived];
	}

	// $contact: Name y Email opcionales. Con sesión y sin $anonymous se envía con la cuenta y se ignoran.
	public function SendComment(int $publishedWorkId, $data, $contact, bool $anonymous, CommentCaptcha $captcha): array
	{
		Profiling::BeginTimer();
		$draftWorkId = PublishDataTables::Unshardify($publishedWorkId);
		$policy = $this->policies->Get($draftWorkId);
		if ($policy->Enabled() == false)
			throw new PublicException('La cartografía no recibe comentarios.');
		$item = AnnotationItemData::FromClient($data, $policy->Types());
		$authorId = null;
		$name = null;
		$email = null;
		if (Session::IsAuthenticated() && $anonymous == false)
			$authorId = Session::GetCurrentUser()->GetUserId();
		else
			list($name, $email) = $this->ReadContact($contact);
		$senderHash = hash('sha256', Request::IP());
		$this->CheckSender($authorId, $senderHash, $captcha);
		$itemId = $this->received->Insert($draftWorkId, $item, $authorId, $name, $email, $senderHash);
		if ($policy->NotifyByEmail())
			$this->Notify($draftWorkId, $item);
		Profiling::EndTimer();
		return ['Id' => $itemId];
	}

	public function GetReceived(int $draftWorkId, ?string $status): array
	{
		if ($status !== null)
			ReceivedStatus::Check($status);
		return [
			'Items' => $this->received->ItemsOfWork($draftWorkId, $status),
			'Counts' => $this->received->StatusCounts($draftWorkId)
		];
	}

	public function ExportReceived(int $draftWorkId, string $format): array
	{
		Profiling::BeginTimer();
		$file = AnnotationExporter::Export($format, 'Comentarios recibidos', $this->received->ItemsOfWork($draftWorkId, null));
		Profiling::EndTimer();
		return $file;
	}

	public function SetStatus(int $draftWorkId, int $itemId, string $status): array
	{
		ReceivedStatus::Check($status);
		$this->FindInWorkOrFail($draftWorkId, $itemId);
		$this->received->SetStatus($itemId, $status);
		return $this->received->Find($itemId);
	}

	public function UpdateReceived(int $draftWorkId, int $itemId, $data): array
	{
		$current = $this->FindInWorkOrFail($draftWorkId, $itemId);
		if (is_array($data) && isset($data['Type']) && $data['Type'] !== $current['Type'])
			throw new PublicException('El tipo de un elemento no se puede cambiar.');
		$item = AnnotationItemData::FromClient($data, [$current['Type']]);
		$this->received->Update($itemId, $item);
		return $this->received->Find($itemId);
	}

	public function DeleteReceived(int $draftWorkId, int $itemId): void
	{
		$this->FindInWorkOrFail($draftWorkId, $itemId);
		$this->received->Delete($itemId);
	}

	private function FindInWorkOrFail(int $draftWorkId, int $itemId): array
	{
		$item = $this->received->Find($itemId);
		if ($item === null || intval($item['WorkId']) !== $draftWorkId)
			throw new PublicException('El elemento recibido no existe.');
		return $item;
	}

	// Sin cuenta: se exige haber resuelto la verificación y se limita la frecuencia por origen.
	private function CheckSender(?int $authorId, string $senderHash, CommentCaptcha $captcha): void
	{
		if (Session::IsAuthenticated() == false && $captcha->IsSolved() == false)
			throw new PublicException('Debe resolver la verificación antes de enviar un comentario.');
		if ($authorId === null && AnonymousRateLimit::IsExceeded($this->received->CountRecentBySender($senderHash)))
			throw new PublicException('Se superó la cantidad de comentarios permitida por hora. Intente más tarde.');
	}

	private function ReadContact($contact): array
	{
		if ($contact === null)
			return [null, null];
		if (is_array($contact) == false)
			throw new PublicException('Los datos de contacto no son válidos.');
		return [$this->ReadContactField($contact, 'Name', self::MAX_CONTACT_NAME),
			$this->ReadContactEmail($contact)];
	}

	private function ReadContactField(array $contact, string $key, int $maxLength): ?string
	{
		if (isset($contact[$key]) == false || $contact[$key] === '')
			return null;
		if (is_string($contact[$key]) == false)
			throw new PublicException('Los datos de contacto no son válidos.');
		$value = trim($contact[$key]);
		if (mb_strlen($value) > $maxLength)
			throw new PublicException('Los datos de contacto superan la longitud permitida.');
		return $value;
	}

	private function ReadContactEmail(array $contact): ?string
	{
		$email = $this->ReadContactField($contact, 'Email', self::MAX_CONTACT_EMAIL);
		if ($email !== null && filter_var($email, FILTER_VALIDATE_EMAIL) === false)
			throw new PublicException('El correo indicado no es válido.');
		return $email;
	}

	// Un fallo de correo no debe impedir que el comentario quede recibido: se registra y se continúa.
	private function Notify(int $draftWorkId, AnnotationItemData $item): void
	{
		foreach ($this->policies->AdministratorEmails($draftWorkId) as $address)
		{
			$this->SendNotification($address, $draftWorkId, $item);
		}
	}

	private function SendNotification(string $address, int $draftWorkId, AnnotationItemData $item): void
	{
		$mail = new Mail();
		$mail->to = $address;
		$mail->subject = 'Nuevo comentario recibido en Poblaciones';
		$vals = [];
		$vals['title'] = $mail->subject;
		$vals['type'] = 'Comentarios recibidos';
		$vals['message'] = 'Se recibió un nuevo elemento en una de sus cartografías: "' . $item->Caption . '"';
		$vals['url'] = Links::GetBackofficeWorkUrl($draftWorkId);
		try
		{
			$mail->message = App::RenderMessage('createNotification.html.twig', $vals);
			$mail->Send(false, true);
		}
		catch (\Exception $e)
		{
			Log::HandleSilentException($e);
		}
	}
}
