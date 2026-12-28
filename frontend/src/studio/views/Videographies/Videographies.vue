<template>
	<div class="md-layout">
		<div class="md-layout-item md-size-100 sections" role="tablist">
			<md-button v-for="item in sections" :key="item.Id" role="tab" :aria-selected="String(item.Id === section)"
								 :class="{ 'md-raised md-primary': item.Id === section }" @click="section = item.Id">{{ item.Caption }}</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<section-help>{{ help }}</section-help>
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
import SectionHelp from '../../components/SectionHelp';

export default {
	name: 'Videographies',
	components: { Overview, Texts, Indicators, VoiceLevels, Templates, Styles, SectionHelp },
	data() {
		return {
			section: this.$route.query.section || 'overview',
			sections: [
				{ Id: 'overview', Caption: 'Estado', Help: 'Videos cortos que el sitio compone con los datos de cada lugar. Aquí se cargan las definiciones y se recalculan las videografías ya guardadas.' },
				{ Id: 'texts', Caption: 'Textos', Help: 'Frases con las que se arman las videografías. Las nuevas usan solo las aprobadas.' },
				{ Id: 'indicators', Caption: 'Indicadores', Help: 'Datos que las videografías pueden mencionar y cómo se nombran en pantalla y en la voz. Haga clic en una fila para editarla.' },
				{ Id: 'levels', Caption: 'Niveles', Help: 'Cómo se nombra cada tipo de lugar en las frases y en los títulos. Haga clic en una fila para editarla.' },
				{ Id: 'templates', Caption: 'Plantillas y vista previa', Help: 'Cada plantilla es un guion posible para un tema. El interruptor define si se usa en las videografías nuevas y se guarda al cambiarlo.' },
				{ Id: 'styles', Caption: 'Estilos y recursos', Help: 'Aspecto y música de las videografías nuevas: a cada una le toca una opción habilitada de cada clase. Se guarda al cambiar y no altera las ya guardadas.' }
			]
		};
	},
	computed: {
		help() {
			return this.sections.find((item) => item.Id === this.section).Help;
		}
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
