<?php

namespace helena\entities\content;

use Doctrine\ORM\Mapping as ORM;
use helena\db\backoffice\annotations\ClientReadonly;

/**
 * Novedad o página de texto.
 *
 * @ORM\Table(name="content_page")
 * @ORM\Entity
 */
class ContentPage
{
	/**
	 * @ORM\Column(name="cpa_id", type="integer", nullable=false)
	 * @ORM\Id
	 * @ORM\GeneratedValue(strategy="IDENTITY")
	 */
	private $Id;

	/**
	 * @ORM\Column(name="cpa_type", type="string", nullable=false)
	 */
	private $Type;

	/**
	 * @ORM\Column(name="cpa_caption", type="string", nullable=false)
	 */
	private $Caption;

	/**
	 * @ORM\Column(name="cpa_slug", type="string", nullable=false)
	 */
	private $Slug;

	/**
	 * @ORM\Column(name="cpa_summary", type="text", nullable=true)
	 */
	private $Summary;

	/**
	 * @ORM\Column(name="cpa_body", type="text", nullable=true)
	 */
	private $Body;

	/**
	 * @ORM\Column(name="cpa_image", type="string", nullable=true)
	 * @ClientReadonly
	 */
	private $Image;

	/**
	 * @ORM\Column(name="cpa_image_description", type="string", nullable=true)
	 */
	private $ImageDescription;

	/**
	 * @ORM\Column(name="cpa_status", type="string", nullable=false)
	 */
	private $Status;

	/**
	 * @ORM\Column(name="cpa_date", type="string", nullable=false)
	 */
	private $Date;

	/**
	 * @ORM\Column(name="cpa_work_id", type="integer", nullable=true)
	 */
	private $WorkId;

	/**
	 * @ORM\Column(name="cpa_boundary_id", type="integer", nullable=true)
	 */
	private $BoundaryId;

	/**
	 * @ORM\Column(name="cpa_update", type="string", nullable=false)
	 * @ClientReadonly
	 */
	private $Update;

	/**
	 * @ORM\Column(name="cpa_user_id", type="integer", nullable=true)
	 * @ClientReadonly
	 */
	private $UserId;

	public function getId()
	{
		return $this->Id;
	}

	public function setId($id)
	{
		$this->Id = $id;
	}

	public function getType()
	{
		return $this->Type;
	}

	public function setType($type)
	{
		$this->Type = $type;
	}

	public function getCaption()
	{
		return $this->Caption;
	}

	public function setCaption($caption)
	{
		$this->Caption = $caption;
	}

	public function getSlug()
	{
		return $this->Slug;
	}

	public function setSlug($slug)
	{
		$this->Slug = $slug;
	}

	public function getSummary()
	{
		return $this->Summary;
	}

	public function setSummary($summary)
	{
		$this->Summary = $summary;
	}

	public function getBody()
	{
		return $this->Body;
	}

	public function setBody($body)
	{
		$this->Body = $body;
	}

	public function getImage()
	{
		return $this->Image;
	}

	public function setImage($image)
	{
		$this->Image = $image;
	}

	public function getImageDescription()
	{
		return $this->ImageDescription;
	}

	public function setImageDescription($imageDescription)
	{
		$this->ImageDescription = $imageDescription;
	}

	public function getStatus()
	{
		return $this->Status;
	}

	public function setStatus($status)
	{
		$this->Status = $status;
	}

	public function getDate()
	{
		return $this->Date;
	}

	public function setDate($date)
	{
		$this->Date = $date;
	}

	public function getWorkId()
	{
		return $this->WorkId;
	}

	public function setWorkId($workId)
	{
		$this->WorkId = $workId;
	}

	public function getBoundaryId()
	{
		return $this->BoundaryId;
	}

	public function setBoundaryId($boundaryId)
	{
		$this->BoundaryId = $boundaryId;
	}

	public function getUpdate()
	{
		return $this->Update;
	}

	public function setUpdate($update)
	{
		$this->Update = $update;
	}

	public function getUserId()
	{
		return $this->UserId;
	}

	public function setUserId($userId)
	{
		$this->UserId = $userId;
	}
}
