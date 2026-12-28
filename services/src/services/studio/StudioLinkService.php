<?php

namespace helena\services\studio;

use helena\classes\App;
use helena\entities\content as entities;
use helena\services\common\BaseService;
use minga\framework\Profiling;
use minga\framework\PublicException;

class StudioLinkService extends BaseService
{
	public const BLOCKS = ['footer_site', 'footer_data', 'footer_social', 'footer_logo', 'header_logo', 'needs', 'home_row'];

	public function GetLinks() : array
	{
		Profiling::BeginTimer();
		$ret = App::Orm()->findAll(entities\ContentLink::class, ['Block' => 'ASC', 'Order' => 'ASC']);
		Profiling::EndTimer();
		return $ret;
	}

	public function UpdateLink(entities\ContentLink $link) : string
	{
		if (!in_array($link->getBlock(), self::BLOCKS, true))
			throw new PublicException('El bloque del enlace no es válido.');
		if (trim((string) $link->getCaption()) === '')
			throw new PublicException('El enlace necesita un texto.');
		if ($link->getOrder() === null)
			$link->setOrder($this->NextOrder($link->getBlock()));

		$this->SaveWithHistory('content_link', $link);
		return self::OK;
	}

	public function DeleteLink(int $linkId) : string
	{
		$link = App::Orm()->find(entities\ContentLink::class, $linkId);
		(new ContentHistory())->Record('content_link', $linkId);
		App::Orm()->delete($link);
		ContentHistory::MarkContentChanged();
		return self::OK;
	}

	public function SetLinksOrder(array $linkIds) : string
	{
		Profiling::BeginTimer();
		$history = new ContentHistory();
		foreach (array_values($linkIds) as $order => $linkId)
		{
			$history->Record('content_link', intval($linkId));
			App::Db()->exec("UPDATE content_link SET clk_order = ? WHERE clk_id = ?", [$order, intval($linkId)]);
		}
		ContentHistory::MarkContentChanged();
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function GetRedirects() : array
	{
		return App::Orm()->findAll(entities\ContentRedirect::class, ['Source' => 'ASC']);
	}

	public function UpdateRedirect(entities\ContentRedirect $redirect) : string
	{
		Profiling::BeginTimer();
		$redirect->setSource(self::NormalizeSource((string) $redirect->getSource()));
		if ($redirect->getSource() === '' || trim((string) $redirect->getTarget()) === '')
			throw new PublicException('La redirección necesita la ruta anterior y el destino.');
		$duplicates = App::Db()->fetchScalarInt("SELECT COUNT(*) FROM content_redirect WHERE crd_source = ? AND crd_id <> ?",
			[$redirect->getSource(), intval($redirect->getId())]);
		if ($duplicates > 0)
			throw new PublicException('Ya hay una redirección para esa ruta.');

		$this->SaveWithHistory('content_redirect', $redirect);
		$result = self::OK;
		Profiling::EndTimer();
		return $result;
	}

	public function DeleteRedirect(int $redirectId) : string
	{
		$redirect = App::Orm()->find(entities\ContentRedirect::class, $redirectId);
		(new ContentHistory())->Record('content_redirect', $redirectId);
		App::Orm()->delete($redirect);
		ContentHistory::MarkContentChanged();
		return self::OK;
	}

	/** Las rutas anteriores se guardan sin dominio ni barras en los extremos. */
	public static function NormalizeSource(string $source) : string
	{
		$path = preg_replace('#^https?://[^/]+#i', '', trim($source));
		return trim($path, '/');
	}

	private function NextOrder(string $block) : int
	{
		Profiling::BeginTimer();
		$result = App::Db()->fetchScalarInt("SELECT IFNULL(MAX(clk_order) + 1, 0) FROM content_link WHERE clk_block = ?", [$block]);
		Profiling::EndTimer();
		return $result;
	}

	private function SaveWithHistory(string $table, $entity) : void
	{
		$history = new ContentHistory();
		$isNew = !$entity->getId();
		if (!$isNew)
			$history->Record($table, $entity->getId());
		App::Orm()->save($entity);
		if ($isNew)
			$history->RecordCreation($table, $entity->getId());
		ContentHistory::MarkContentChanged();
	}
}
