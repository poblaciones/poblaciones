<template>
	<div class="md-layout">
		<div class="md-layout-item md-size-100 sections" role="tablist">
			<md-button v-for="item in sections" :key="item.Id" role="tab" :aria-selected="String(item.Id === section)"
								 :class="{ 'md-raised md-primary': item.Id === section }" @click="section = item.Id">{{ item.Caption }}</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<overview v-if="section === 'overview'"></overview>
			<texts v-else-if="section === 'texts'"></texts>
			<indicators v-else-if="section === 'indicators'"></indicators>
			<voice-levels v-else-if="section === 'levels'"></voice-levels>
			<templates v-else-if="section === 'templates'"></templates>
			<styles v-else></styles>
		</div>
	</div>
</template>

<script>
import Overview from './Overview';
import Texts from './Texts';
import Indicators from './Indicators';
import VoiceLevels from './VoiceLevels';
import Templates from './Templates';
import Styles from './Styles';

export default {
	name: 'Videographies',
	components: { Overview, Texts, Indicators, VoiceLevels, Templates, Styles },
	data() {
		return {
			section: this.$route.query.section || 'overview',
			sections: [
				{ Id: 'overview', Caption: 'Estado' },
				{ Id: 'texts', Caption: 'Textos' },
				{ Id: 'indicators', Caption: 'Indicadores' },
				{ Id: 'levels', Caption: 'Niveles' },
				{ Id: 'templates', Caption: 'Plantillas y vista previa' },
				{ Id: 'styles', Caption: 'Estilos y recursos' }
			]
		};
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.sections {
		display: flex;
		flex-wrap: wrap;
		border-bottom: 1px solid #ddd;
		margin-bottom: 12px;
	}
</style>
