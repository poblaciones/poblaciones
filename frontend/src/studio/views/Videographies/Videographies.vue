<template>
	<div class="md-layout">
		<div class="md-layout-item md-size-100 sections" role="tablist">
			<md-button v-for="item in sections" :key="item.Id" role="tab" :aria-selected="String(item.Id === section)"
								 :class="{ 'md-raised md-primary': item.Id === section }" @click="section = item.Id">{{ item.Caption }}</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<section-help>{{ help }}</section-help>
			<styles v-if="section === 'styles'"></styles>
			<templates v-else-if="section === 'templates'"></templates>
			<indicators v-else-if="section === 'indicators'"></indicators>
			<voice-levels v-else-if="section === 'levels'"></voice-levels>
			<voice-diagnosis v-else-if="section === 'diagnosis'"></voice-diagnosis>
			<update v-else-if="section === 'update'"></update>
			<texts v-else-if="section === 'texts'"></texts>
			<overview v-else></overview>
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
import Update from './Update';
import VoiceDiagnosis from './VoiceDiagnosis';
import SectionHelp from '../../components/SectionHelp';

export default {
	name: 'Videographies',
	components: { Overview, Texts, Indicators, VoiceLevels, Templates, Styles, VoiceDiagnosis, Update, SectionHelp },
	data() {
		return {
			section: this.$route.query.section || 'styles',
			sections: [
				{ Id: 'styles', Caption: 'Estilos', Help: 'Aspecto y música de las videografías nuevas: a cada una le toca una opción habilitada de cada clase. Se guarda al cambiar y no altera las ya guardadas.' },
				{ Id: 'templates', Caption: 'Plantillas por temática', Help: 'Cada plantilla es un guion posible para un tema. El interruptor define si se usa en las videografías nuevas y se guarda al cambiarlo.' },
				{ Id: 'indicators', Caption: 'Indicadores', Help: 'Datos que las videografías pueden mencionar y cómo se nombran en pantalla y en la voz. Haga clic en una fila para editarla.' },
				{ Id: 'levels', Caption: 'Etiquetas', Help: 'Cómo se nombra cada tipo de lugar en las frases y en los títulos. Haga clic en una fila para editarla.' },
				{ Id: 'diagnosis', Caption: 'Revisar voz', Help: 'Muestra las piezas de voz con las que se arma una videografía, para escuchar cada una y encontrar las que faltan o están mal.' },
				{ Id: 'update', Caption: 'Actualizar', Help: 'Pone al día las videografías guardadas con las cifras y los textos actuales, y crea las que faltan.' },
				{ Id: 'texts', Caption: 'Frases', Help: 'Frases con las que se arman las videografías. Las nuevas usan solo las aprobadas.' },
				{ Id: 'overview', Caption: 'Estado', Help: 'Videos cortos que el sitio compone con los datos de cada lugar. Aquí se cargan las definiciones, se incorporan frases propuestas y se informa sobre la voz.' }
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
