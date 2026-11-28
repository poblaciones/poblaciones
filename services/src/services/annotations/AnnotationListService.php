<?php

namespace helena\services\annotations;

use helena\classes\App;
use helena\classes\Links;
use helena\classes\Session;
use helena\classes\annotations\AnnotationListData;
use helena\classes\annotations\AnnotationRoles;
use helena\classes\annotations\PermissionsDiff;
use helena\db\annotations\AnnotationListModel;
use helena\db\frontend\UserModel;
use helena\services\backoffice\PermissionsService;
use helena\services\backoffice\UserService;
use minga\framework\Log;
use minga\framework\Mail;
use minga\framework\Profiling;
use minga\framework\PublicException;

class AnnotationListService
{
	private AnnotationListModel $lists;

	public function __construct()
	{
		$this->lists = new AnnotationListModel();
	}

	public function GetLists(int $userId): array
	{
		Profiling::BeginTimer();
		$result = [];
		foreach ($this->lists->ListsForUser($userId) as $row)
		{
			$list = $this->ToClient($row, $row['Role'], $row['IsOwner'] == 1);
			$list['OwnerName'] = $row['OwnerName'];
			$list['ItemCount'] = intval($row['ItemCount']);
			$result[] = $list;
		}
		Profiling::EndTimer();
		return $result;
	}

	// Para el popup «Configurar»: quien administra recibe además las personas con acceso.
	public function GetList(int $listId, int $userId): array
	{
		Profiling::BeginTimer();
		$list = $this->FindOrFail($listId);
		$role = $this->RoleOrFail($listId, $userId);
		$result = $this->ToClient($list, $role, $this->IsOwner($list, $userId));
		if (AnnotationRoles::CanAdminister($role))
		{
			$result['Permissions'] = $this->ClientPermissions($listId);
			$owner = $this->lists->Owner($listId);
			$result['Owner'] = ['Identifier' => $owner['Email'], 'Name' => $owner['Name']];
		}
		Profiling::EndTimer();
		return $result;
	}

	public function CreateList(int $userId, $data): array
	{
		Profiling::BeginTimer();
		$input = AnnotationListData::FromClient($data);
		$this->CheckBaseWork($input->WorkId);
		$listId = $this->lists->Insert($userId, $input->Name, $input->WorkId, $input->Type, $input->Color);
		$this->ApplyPermissions($listId, PermissionsDiff::Compute([], $input->Permissions));
		Profiling::EndTimer();
		return $this->GetList($listId, $userId);
	}

	public function UpdateList(int $listId, int $userId, $data): array
	{
		Profiling::BeginTimer();
		$this->RequireAdministrator($listId, $userId);
		$input = AnnotationListData::FromClient($data);
		$this->CheckBaseWork($input->WorkId);
		$this->CheckTypeChange($this->FindOrFail($listId), $input->Type);
		$this->lists->Update($listId, $input->Name, $input->WorkId, $input->Type, $input->Color);
		$current = $this->CurrentPermissions($listId);
		$this->ApplyPermissions($listId, PermissionsDiff::Compute($current, $input->Permissions));
		Profiling::EndTimer();
		return $this->GetList($listId, $userId);
	}

	// Solo la persona propietaria elimina la lista; el resto la deja de ver.
	public function DeleteList(int $listId, int $userId): void
	{
		$list = $this->FindOrFail($listId);
		if ($this->IsOwner($list, $userId) == false)
			throw new PublicException('Solo la persona propietaria puede eliminar la lista.');
		$this->lists->Delete($listId);
	}

	public function StopViewing(int $listId, int $userId): void
	{
		$list = $this->FindOrFail($listId);
		if ($this->IsOwner($list, $userId))
			throw new PublicException('La persona propietaria no puede dejar de ver su lista: puede eliminarla.');
		$this->RoleOrFail($listId, $userId);
		$this->lists->RemovePermission($listId, $userId);
	}

	// Devuelve el nivel de acceso de la cuenta, o lanza si la lista no existe o no tiene acceso.
	public function RoleOrFail(int $listId, int $userId): string
	{
		$role = $this->lists->RoleOf($listId, $userId);
		if ($role === null)
			throw new PublicException('La lista no existe o no tiene acceso a ella.');
		return $role;
	}

	public function RequireEditor(int $listId, int $userId): array
	{
		$list = $this->FindOrFail($listId);
		if (AnnotationRoles::CanEdit($this->RoleOrFail($listId, $userId)) == false)
			throw new PublicException('No tiene permisos para modificar los elementos de esta lista.');
		return $list;
	}

	public function RequireAdministrator(int $listId, int $userId): void
	{
		if (AnnotationRoles::CanAdminister($this->RoleOrFail($listId, $userId)) == false)
			throw new PublicException('No tiene permisos para configurar esta lista.');
	}

	public function FindOrFail(int $listId): array
	{
		$list = $this->lists->Find($listId);
		if ($list === null)
			throw new PublicException('La lista no existe o no tiene acceso a ella.');
		return $list;
	}

	private function IsOwner(array $list, int $userId): bool
	{
		return intval($list['OwnerId']) === $userId;
	}

	// Los elementos guardados deben seguir siendo del tipo de su lista.
	private function CheckTypeChange(array $list, string $type): void
	{
		if ($list['Type'] !== $type && $this->lists->ItemCount(intval($list['Id'])) > 0)
			throw new PublicException('No se puede cambiar el tipo de una lista que ya tiene elementos.');
	}

	private function CheckBaseWork(?int $workId): void
	{
		if ($workId === null)
			return;
		if (Session::IsWorkPublicOrAccessible($workId) == false)
			throw new PublicException('La cartografía base no existe o no es accesible.');
	}

	private function ToClient(array $row, string $role, bool $isOwner): array
	{
		$workId = null;
		if ($row['WorkId'] !== null)
			$workId = intval($row['WorkId']);
		return [
			'Id' => intval($row['Id']),
			'Name' => $row['Caption'],
			'Role' => AnnotationRoles::ToClient($role, $isOwner),
			'Type' => $row['Type'],
			'Color' => $this->ColorToClient($row['Color']),
			'WorkId' => $workId,
			'WorkName' => $row['WorkName']
		];
	}

	private function ColorToClient(?string $color): ?string
	{
		if ($color === null)
			return null;
		return '#' . $color;
	}

	private function CurrentPermissions(int $listId): array
	{
		$permissions = [];
		foreach ($this->lists->Permissions($listId) as $row)
		{
			$permissions[strtolower($row['Email'])] = $row['Role'];
		}
		return $permissions;
	}

	private function ClientPermissions(int $listId): array
	{
		$permissions = [];
		foreach ($this->lists->Permissions($listId) as $row)
		{
			$permissions[] = ['Identifier' => $row['Email'], 'Name' => $row['Name'], 'Role' => AnnotationRoles::ToClient($row['Role'], false)];
		}
		return $permissions;
	}

	private function ApplyPermissions(int $listId, PermissionsDiff $diff): void
	{
		$list = $this->FindOrFail($listId);
		$userService = new UserService();
		foreach ($diff->Add as $email => $role)
		{
			$user = $userService->GetOrCreate($email);
			$this->AddPermission($list, intval($user->getId()), $email, $role);
		}
		foreach ($diff->Change as $email => $role)
		{
			$this->lists->SetPermission($listId, $this->ExistingUserId($email), $role);
		}
		foreach ($diff->Remove as $email)
		{
			$this->lists->RemovePermission($listId, $this->ExistingUserId($email));
		}
	}

	private function ExistingUserId(string $email): int
	{
		$user = (new UserModel())->GetUserByEmail($email);
		if ($user === null)
			throw new PublicException('No se encontró a la persona ' . $email . '.');
		return intval($user['usr_id']);
	}

	private function AddPermission(array $list, int $granteeId, string $email, string $role): void
	{
		if ($this->IsOwner($list, $granteeId))
			throw new PublicException('La persona propietaria ya tiene acceso total a la lista.');
		$this->lists->SetPermission(intval($list['Id']), $granteeId, $role);
		$this->NotifyInvitation($list, $email, $role);
	}

	// Un fallo de correo no debe impedir compartir la lista: se registra y se continúa.
	private function NotifyInvitation(array $list, string $email, string $role): void
	{
		$mail = new Mail();
		$mail->to = $email;
		$mail->subject = 'Lista de anotaciones compartida en Poblaciones';
		$vals = [];
		$vals['title'] = $mail->subject;
		$vals['type'] = 'Lista';
		$vals['message'] = 'Se compartió con usted la lista de anotaciones "' . $list['Caption'] . '" '
			. PermissionsService::GetRoleLabel($role);
		$vals['url'] = Links::GetMapUrl();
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
