<?php

namespace helena\entities\content;

use Doctrine\ORM\Mapping as ORM;

/**
 * @ORM\Table(name="content_video_type")
 * @ORM\Entity
 */
class ContentVideoType
{
	/**
	 * @ORM\Column(name="cvt_id", type="integer", nullable=false)
	 * @ORM\Id
	 * @ORM\GeneratedValue(strategy="IDENTITY")
	 */
	private $Id;

	/**
	 * @ORM\Column(name="cvt_caption", type="string", nullable=false)
	 */
	private $Caption;

	/**
	 * @ORM\Column(name="cvt_caption_plural", type="string", nullable=false)
	 */
	private $CaptionPlural;

	/**
	 * @ORM\Column(name="cvt_slug", type="string", nullable=false)
	 */
	private $Slug;

	/**
	 * @ORM\Column(name="cvt_order", type="integer", nullable=false)
	 */
	private $Order;

	/**
	 * @ORM\Column(name="cvt_profile", type="string", nullable=false)
	 */
	private $Profile;

	/**
	 * @ORM\Column(name="cvt_file_prefix", type="string", nullable=false)
	 */
	private $FilePrefix;

	public function getId()
	{
		return $this->Id;
	}

	public function setId($id)
	{
		$this->Id = $id;
	}

	public function getCaption()
	{
		return $this->Caption;
	}

	public function setCaption($caption)
	{
		$this->Caption = $caption;
	}

	public function getCaptionPlural()
	{
		return $this->CaptionPlural;
	}

	public function setCaptionPlural($captionPlural)
	{
		$this->CaptionPlural = $captionPlural;
	}

	public function getSlug()
	{
		return $this->Slug;
	}

	public function setSlug($slug)
	{
		$this->Slug = $slug;
	}

	public function getOrder()
	{
		return $this->Order;
	}

	public function setOrder($order)
	{
		$this->Order = $order;
	}

	public function getProfile()
	{
		return $this->Profile;
	}

	public function setProfile($profile)
	{
		$this->Profile = $profile;
	}

	public function getFilePrefix()
	{
		return $this->FilePrefix;
	}

	public function setFilePrefix($filePrefix)
	{
		$this->FilePrefix = $filePrefix;
	}
}
