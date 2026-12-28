<?php

namespace helena\entities\content;

use Doctrine\ORM\Mapping as ORM;

/**
 * @ORM\Table(name="content_redirect")
 * @ORM\Entity
 */
class ContentRedirect
{
	/**
	 * @ORM\Column(name="crd_id", type="integer", nullable=false)
	 * @ORM\Id
	 * @ORM\GeneratedValue(strategy="IDENTITY")
	 */
	private $Id;

	/**
	 * @ORM\Column(name="crd_source", type="string", nullable=false)
	 */
	private $Source;

	/**
	 * @ORM\Column(name="crd_target", type="string", nullable=false)
	 */
	private $Target;

	public function getId()
	{
		return $this->Id;
	}

	public function setId($id)
	{
		$this->Id = $id;
	}

	public function getSource()
	{
		return $this->Source;
	}

	public function setSource($source)
	{
		$this->Source = $source;
	}

	public function getTarget()
	{
		return $this->Target;
	}

	public function setTarget($target)
	{
		$this->Target = $target;
	}
}
