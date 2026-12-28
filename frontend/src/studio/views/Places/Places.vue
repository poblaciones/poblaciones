<template>
	<div class="md-layout">
		<div class="md-layout-item md-size-100 sections" role="tablist">
			<md-button v-for="item in sections" :key="item.Id" role="tab" :aria-selected="String(item.Id === section)"
								 :class="{ 'md-raised md-primary': item.Id === section }" @click="section = item.Id">{{ item.Caption }}</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<section-help>{{ help }}</section-help>
			<levels v-if="section === 'levels'"></levels>
			<measures v-else-if="section === 'measures'"></measures>
			<editions v-else-if="section === 'editions'"></editions>
			<calculation v-else-if="section === 'calculation'"></calculation>
			<place-check v-else></place-check>
		</div>
	</div>
</template>

<script>
import Levels from './Levels';
import Measures from './Measures';
import Editions from './Editions';
import Calculation from './Calculation';
import PlaceCheck from './PlaceCheck';
import SectionHelp from '../../components/SectionHelp';

export default {
	name: 'Places',
	components: { Levels, Measures, Editions, Calculation, PlaceCheck, SectionHelp },
	data() {
		return {
			section: this.$route.query.section || 'levels',
			sections: [
				{ Id: 'levels', Caption: 'Niveles', Help: 'Tipos de lugar con ficha propia en el sitio y en cuáles se desagrega cada uno. Las excepciones cambian el nombre o quitan las fichas en casos puntuales.' },
				{ Id: 'measures', Caption: 'Medidas', Help: 'Datos que muestran las fichas de lugar y las tablas, con el indicador y las variables de donde sale cada uno en cada edición.' },
				{ Id: 'editions', Caption: 'Ediciones', Help: 'Relevamientos con los que se comparan los lugares a lo largo del tiempo: cómo se nombran, qué alcance tienen y de qué fecha son.' },
				{ Id: 'calculation', Caption: 'Recalcular', Help: 'Vuelve a calcular los datos de las fichas de lugar a partir de las cartografías publicadas. Se usa después de cambiar cartografías, niveles o medidas.' },
				{ Id: 'check', Caption: 'Comprobar un lugar', Help: 'Compara, para un lugar, los valores calculados para su ficha con los que da el visor. No modifica nada.' }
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
