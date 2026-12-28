<?php

namespace helena\entities\content;

use Doctrine\ORM\Mapping as ORM;

/**
 * @ORM\Table(name="content_link")
 * @ORM\Entity
 */
class ContentLink
{
	/**
	 * @ORM\Column(name="clk_id", type="integer", nullable=false)
	 * @ORM\Id
	 * @ORM\GeneratedValue(strategy="IDENTITY")
	 */
	private $Id;

	/**
	 * @ORM\Column(name="clk_block", type="string", nullable=false)
	 */
	private $Block;

	/**
	 * @ORM\Column(name="clk_caption", type="string", nullable=false)
	 */
	private $Caption;

	/**
	 * @ORM\Column(name="clk_url", type="string", nullable=true)
	 */
	private $Url;

	/**
	 * @ORM\Column(name="clk_icon", type="string", nullable=true)
	 */
	private $Icon;

	/**
	 * @ORM\Column(name="clk_metric_group_id", type="integer", nullable=true)
	 */
	private $TopicId;

	/**
	 * @ORM\Column(name="clk_video_id", type="integer", nullable=true)
	 */
	private $VideoId;

	/**
	 * @ORM\Column(name="clk_summary", type="text", nullable=true)
	 */
	private $Summary;

	/**
	 * @ORM\Column(name="clk_order", type="integer", nullable=false)
	 */
	private $Order;

	public function getId()
	{
		return $this->Id;
	}

	public function setId($id)
	{
		$this->Id = $id;
	}

	public function getBlock()
	{
		return $this->Block;
	}

	public function setBlock($block)
	{
		$this->Block = $block;
	}

	public function getCaption()
	{
		return $this->Caption;
	}

	public function setCaption($caption)
	{
		$this->Caption = $caption;
	}

	public function getUrl()
	{
		return $this->Url;
	}

	public function setUrl($url)
	{
		$this->Url = $url;
	}

	public function getIcon()
	{
		return $this->Icon;
	}

	public function setIcon($icon)
	{
		$this->Icon = $icon;
	}

	public function getTopicId()
	{
		return $this->TopicId;
	}

	public function setTopicId($topicId)
	{
		$this->TopicId = $topicId;
	}

	public function getVideoId()
	{
		return $this->VideoId;
	}

	public function setVideoId($videoId)
	{
		$this->VideoId = $videoId;
	}

	public function getSummary()
	{
		return $this->Summary;
	}

	public function setSummary($summary)
	{
		$this->Summary = $summary;
	}

	public function getOrder()
	{
		return $this->Order;
	}

	public function setOrder($order)
	{
		$this->Order = $order;
	}
}
