<template>
	<p class="sectionHelp"><slot></slot></p>
</template>

<script>
export default {
	name: 'SectionHelp'
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.sectionHelp {
		max-width: 760px;
		margin: 4px 0 16px;
		color: #5f6b72;
		line-height: 1.5;
	}
</style>
